#!/bin/bash
set -euo pipefail;
W="${W:-$HOME/BlackwellEngine-build/arm64}";
export PATH="$W/toolchains/llvm-mingw/bin:$(brew --prefix bison)/bin:$PATH";
SRC="${WINE_SRC:-wine-11.18}";
export MACOSX_DEPLOYMENT_TARGET="${MACOSX_DEPLOYMENT_TARGET:-11.0}";
cd $W/build;
if [ ! -f Makefile ]; then
    ../src/$SRC/configure --prefix="$W/out/engine" --enable-archs=arm64ec,aarch64,i386 --with-mingw --without-x --without-alsa --without-capi --with-coreaudio --without-cups --without-dbus --without-fontconfig --with-freetype --with-gnutls --without-gphoto --without-gstreamer --without-krb5 --without-netapi --without-oss --without-pulse --without-sane --with-sdl --without-udev --without-usb --without-v4l2 --without-pcap --without-ffmpeg --disable-tests --with-vulkan CPPFLAGS="-I$(brew --prefix vulkan-headers)/include -I$(brew --prefix)/include" LDFLAGS="-L$(brew --prefix molten-vk)/lib -L$(brew --prefix)/lib" CC="ccache /usr/bin/clang" CXX="ccache /usr/bin/clang++" arm64ec_CC="ccache arm64ec-w64-mingw32-clang" aarch64_CC="ccache aarch64-w64-mingw32-clang" i386_CC="ccache i686-w64-mingw32-clang" > ../configure.log 2>&1 || { 
        tail -30 ../configure.log;
        exit 1
    };
fi;
grep -E "SONAME_LIB(VULKAN|FREETYPE|GNUTLS|SDL2) " include/config.h;
make -j"$(sysctl -n hw.ncpu)" > ../make.log 2>&1 || { 
    grep -E "error" ../make.log | head -30;
    tail -20 ../make.log;
    exit 1
};
rm -rf $W/out/engine && make install-lib > ../install.log 2>&1;
echo BUILD-OK
