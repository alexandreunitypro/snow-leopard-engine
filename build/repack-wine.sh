#!/bin/bash
set -euo pipefail;
PREV="${1:?previous bundle folder (the one holding engine/)}";
OUT_ENGINE="${2:?wine out/engine}";
VERSION="${3:?version}";
LINE="${4:?BUILD.txt line}";
NAME="Snow Leopard Engine";
test -d "$PREV/engine/lib/wine" && test -f "$PREV/BUILD.txt" || { 
    echo "STOP: $PREV is not a bundle";
    exit 1
};
test -f "$OUT_ENGINE/lib/wine/aarch64-unix/ntdll.so" || { 
    echo "STOP: $OUT_ENGINE is not a Wine build";
    exit 1
};
WORK="$(mktemp -d)";
trap 'rm -rf "$WORK"' EXIT;
B="$WORK/$NAME";
ditto "$PREV" "$B";
W="$B/engine/lib/wine";
echo "== keep what is not Wine";
KEEP="$WORK/keep";
mkdir -p "$KEEP";
for f in aarch64-windows/xtajit64.dll aarch64-windows/xtajit.dll aarch64-unix/libarm64ecfex.so aarch64-unix/libwow64fex.so aarch64-windows/winegstreamer.dll aarch64-unix/winegstreamer.so i386-windows/winegstreamer.dll;
do
    [ -e "$W/$f" ] && { 
        mkdir -p "$KEEP/$(dirname "$f")";
        cp -p "$W/$f" "$KEEP/$f"
    };
done;
for d in mono gecko;
do
    [ -d "$B/engine/share/wine/$d" ] && ditto "$B/engine/share/wine/$d" "$KEEP/share-$d";
done;
echo "== Wine from $OUT_ENGINE";
rm -rf "$B/engine/bin" "$W" "$B/engine/share/wine";
ditto "$OUT_ENGINE/bin" "$B/engine/bin";
ditto "$OUT_ENGINE/lib/wine" "$W";
ditto "$OUT_ENGINE/share/wine" "$B/engine/share/wine";
test -f "$W/aarch64-windows/xgameruntime.dll" && test -f "$W/aarch64-unix/xgameruntime.so" || { 
    echo "STOP: this build has no Xbox runtime";
    exit 1
};
mv "$W/aarch64-windows/xtajit64.dll" "$W/aarch64-windows/xtajit64.dll.wine" 2> /dev/null || true;
( cd "$KEEP" && find . -type f ! -path './share-*' ) | while read -r f; do
    cp -p "$KEEP/$f" "$W/$f";
done;
for d in mono gecko;
do
    [ -d "$KEEP/share-$d" ] && ditto "$KEEP/share-$d" "$B/engine/share/wine/$d";
done;
if [ -n "${MH_FEX_DLL:-}" ]; then
    cp "$MH_FEX_DLL" "$W/aarch64-windows/xtajit64.dll" && echo "  FEX x86-64: $MH_FEX_DLL";
fi;
if [ -n "${MH_FEX_WOW64_DLL:-}" ]; then
    cp "$MH_FEX_WOW64_DLL" "$W/aarch64-windows/xtajit.dll" && echo "  FEX x86: $MH_FEX_WOW64_DLL";
fi;
for f in aarch64-windows/xtajit64.dll aarch64-windows/xtajit.dll aarch64-unix/libarm64ecfex.so aarch64-unix/libwow64fex.so;
do
    test -f "$W/$f" || { 
        echo "STOP: no $f";
        exit 1
    };
done;
if [ -n "${MH_KOSMICKRISP:-}" ]; then
    for f in libvulkan_kosmickrisp.dylib libSPIRV-Tools.dylib kosmickrisp_icd.json;
    do
        test -f "$MH_KOSMICKRISP/$f" || { 
            echo "STOP: no $f in $MH_KOSMICKRISP";
            exit 1
        };
    done;
    rm -rf "$B/renderers/kosmickrisp";
    mkdir -p "$B/renderers/kosmickrisp";
    cp -p "$MH_KOSMICKRISP"/libvulkan_kosmickrisp.dylib "$MH_KOSMICKRISP"/libSPIRV-Tools.dylib "$MH_KOSMICKRISP"/kosmickrisp_icd.json "$B/renderers/kosmickrisp/";
    strip -x "$B/renderers/kosmickrisp/libvulkan_kosmickrisp.dylib" && codesign -f -s - "$B/renderers/kosmickrisp/libvulkan_kosmickrisp.dylib";
    echo "  KosmicKrisp: $MH_KOSMICKRISP";
fi;
echo "== strip debug info";
before=$(du -sm "$B/engine" | cut -f1);
STRIP_PE="${LLVM_STRIP:-$(command -v llvm-strip || true)}";
[ -x "$STRIP_PE" ] || { 
    echo "STOP: llvm-strip not found (llvm-mingw's bin on PATH, or LLVM_STRIP=)";
    exit 1
};
find "$W/aarch64-windows" "$W/i386-windows" \( -name '*.dll' -o -name '*.exe' -o -name '*.sys' -o -name '*.drv' -o -name '*.cpl' -o -name '*.ocx' -o -name '*.acm' -o -name '*.tlb' \) -type f ! -name 'xtajit*' ! -name 'winegstreamer.dll' -print0 | xargs -0 -n 50 "$STRIP_PE" --strip-debug 2> /dev/null || true;
find "$W/aarch64-unix" -name '*.so' -type f ! -name 'lib*fex.so' ! -name 'winegstreamer.so' -print0 | xargs -0 -n 50 strip -x -S 2> /dev/null || true;
strip -x -S "$B/engine/bin/wineserver" 2> /dev/null || true;
echo "  engine: ${before} MB -> $(du -sm "$B/engine" | cut -f1) MB";
echo "== ad-hoc signatures on what was rebuilt or stripped";
find "$W/aarch64-unix" -name '*.so' -type f -print0 | xargs -0 -n 50 codesign -f -s - 2> /dev/null || true;
codesign -f -s - "$B/engine/bin/wineserver" 2> /dev/null || true;
echo "== licence and version in the bundle; the build record beside the archive (private)";
RECORD="$PWD/snow-leopard-engine-$VERSION.build.txt";
cp "$B/BUILD.txt" "$RECORD" 2> /dev/null || : > "$RECORD";
rm -f "$B/NOTICE.md" "$B/BUILD.txt";
cp "$(dirname "$0")/distribution/LICENSE.txt" "$B/LICENSE.txt";
ditto "$(dirname "$0")/distribution/licenses" "$B/licenses";
echo "$VERSION" > "$B/VERSION";
printf '\nSnow Leopard Engine %s (%s): %s\n' "$VERSION" "$(date +%Y-%m-%d)" "$LINE" >> "$RECORD";
for f in aarch64-windows/xtajit64.dll aarch64-windows/xtajit.dll aarch64-unix/ntdll.so aarch64-windows/ntdll.dll;
do
    printf '%s  engine/lib/wine/%s\n' "$(shasum -a 256 "$W/$f" | cut -d' ' -f1)" "$f" >> "$RECORD";
done;
for f in renderers/kosmickrisp/libvulkan_kosmickrisp.dylib renderers/kosmickrisp/libSPIRV-Tools.dylib;
do
    printf '%s  %s\n' "$(shasum -a 256 "$B/$f" | cut -d' ' -f1)" "$f" >> "$RECORD";
done;
TAR="snow-leopard-engine-$VERSION.tar.xz";
echo "== $TAR";
tar -C "$WORK" -cJf "$TAR" "$NAME";
shasum -a 256 "$TAR" | tee "$TAR.sha256";
ls -la "$TAR"
