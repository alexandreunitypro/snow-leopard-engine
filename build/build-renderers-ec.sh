#!/bin/bash
# Snow Leopard Engine's renderers, native: vkd3d-proton (Direct3D 12) and DXVK (DXGI, Direct3D 11 and 10) built as
# ARM64EC, the Windows on ARM code an x86-64 process calls directly. Highball builds the same sources for x86-64, so the
# whole Direct3D-to-Vulkan layer (draws, descriptors, barriers, DXIL/DXBC to SPIR-V) ran under FEX like the game; built
# as ARM64EC it runs at the Mac's own speed and only the game's calls into it cross from x86-64.
# Same pinned commits and the same patches as Highball's renderers-arm64 at highball-engine cc34ff3a (vkd3d-proton
# 0001-0010, dxil-spirv 0001, DXVK 0001-0003), plus engine/patches-renderers-ec (two missing includes the newer
# llvm-mingw's libc++ asks for, and vkd3d-proton's submission queue taking from the front without moving the rest).
#   bash engine/build-renderers-ec.sh <work folder> <output folder>
# Needs: llvm-mingw with arm64ec targets (LLVM_MINGW, default the engine's), meson, ninja, glslang (Homebrew).
set -euo pipefail
W="${1:?work folder}"; OUT="${2:?output folder}"
HERE="$(cd "$(dirname "$0")" && pwd)"
T="${LLVM_MINGW:-$HOME/BlackwellEngine-build/arm64/toolchains/llvm-mingw}/bin"
HB="${HB_ENGINE_TREE:-$HOME/BlackwellEngine-build/research/highball-engine}"
mkdir -p "$W" "$OUT"
command -v glslangValidator > /dev/null || { echo "STOP: glslangValidator missing (brew install glslang)"; exit 1; }

fetch() { # <name> <repo> <commit>
    [ -d "$W/$1/.git" ] && return 0
    git clone -q "$2" "$W/$1"
    git -C "$W/$1" checkout -q "$3"
    git -C "$W/$1" submodule update -q --init --recursive
    for p in $(git -C "$HB" ls-tree -r --name-only cc34ff3a -- "renderers-arm64/$1" | grep '\.patch$'); do
        git -C "$HB" show "cc34ff3a:$p" | git -C "$W/$1" apply
    done
}
fetch vkd3d-proton https://github.com/HansKristian-Work/vkd3d-proton.git 3b10bd7a7ec6a7347e616cf8bea59333afec2255
fetch dxvk https://github.com/doitsujin/dxvk.git 1cad6cd11d8b0edf89113a0d8e4819ade33fbf9c
D="$W/vkd3d-proton/subprojects/dxil-spirv"
if ! grep -q '#include <exception>' "$D/scratch_pool.hpp"; then
    for p in $(git -C "$HB" ls-tree -r --name-only cc34ff3a -- renderers-arm64/dxil-spirv | grep '\.patch$'); do
        git -C "$HB" show "cc34ff3a:$p" | git -C "$D" apply
    done
    git -C "$D/subprojects/dxbc-spirv" apply "$HERE/patches-renderers-ec/dxbc-spirv-0001-small-vector-includes-new.patch"
    git -C "$D" apply "$HERE/patches-renderers-ec/dxil-spirv-0002-scratch-pool-includes-exception.patch"
    git -C "$W/vkd3d-proton" apply "$HERE/patches-renderers-ec/vkd3d-proton-0001-submission-queue-takes-from-the-front.patch"
fi

cat > "$W/cross-arm64ec.txt" <<EOF
[binaries]
c = '$T/arm64ec-w64-mingw32-clang'
cpp = '$T/arm64ec-w64-mingw32-clang++'
ar = '$T/llvm-ar'
strip = '$T/llvm-strip'
windres = '$T/arm64ec-w64-mingw32-windres'
widl = '$T/arm64ec-w64-mingw32-widl'

[properties]
needs_exe_wrapper = true

[host_machine]
system = 'windows'
cpu_family = 'aarch64'
cpu = 'arm64ec'
endian = 'little'
EOF
[ -d "$W/vkd3d-proton/build-ec" ] || meson setup "$W/vkd3d-proton/build-ec" "$W/vkd3d-proton" --cross-file "$W/cross-arm64ec.txt" --buildtype release -Denable_extras=false
ninja -C "$W/vkd3d-proton/build-ec"
[ -d "$W/dxvk/build-ec" ] || meson setup "$W/dxvk/build-ec" "$W/dxvk" --cross-file "$W/cross-arm64ec.txt" --buildtype release -Denable_d3d9=false -Denable_d3d8=false
ninja -C "$W/dxvk/build-ec"

# the overlays the engine puts first in WINEDLLPATH, each DLL marked as a Wine builtin (Wine 11.18 ignores the others)
V="$OUT/renderers/vkd3d/wine/aarch64-windows"; X="$OUT/renderers/dxvk/wine/aarch64-windows"
mkdir -p "$V" "$X"
cp "$W/vkd3d-proton/build-ec/libs/d3d12/d3d12.dll" "$W/vkd3d-proton/build-ec/libs/d3d12core/d3d12core.dll" "$V/"
for f in "$W/dxvk/build-ec/src/dxgi/dxgi.dll" "$W/dxvk/build-ec/src/d3d11/d3d11.dll" "$W/dxvk/build-ec/src/d3d10/d3d10core.dll"; do
    cp "$f" "$V/"; cp "$f" "$X/"
done
python3 -I - "$V"/*.dll "$X"/*.dll <<'PY'
import struct, sys
sig = b"Wine builtin DLL".ljust(32, b"\0")
for f in sys.argv[1:]:
    b = bytearray(open(f, "rb").read())
    assert b[:2] == b"MZ", f
    assert struct.unpack_from("<I", b, 0x3C)[0] >= 0x40 + len(sig), f
    b[0x40:0x40 + len(sig)] = sig
    open(f, "wb").write(b)
PY
mkdir -p "$OUT/licenses"
cp "$W/vkd3d-proton/COPYING" "$OUT/licenses/vkd3d-proton-COPYING"; cp "$W/dxvk/LICENSE" "$OUT/licenses/dxvk-LICENSE"
{
    echo "vkd3d-proton $(git -C "$W/vkd3d-proton" rev-parse HEAD) and DXVK $(git -C "$W/dxvk" rev-parse HEAD), ARM64EC,"
    echo "with highball-engine cc34ff3a renderers-arm64 patches and engine/patches-renderers-ec, $("$T/clang" --version | head -1)"
    (cd "$OUT" && shasum -a 256 renderers/*/wine/aarch64-windows/*.dll)
} > "$OUT/BUILD-renderers.txt"
echo "renderers in $OUT"
