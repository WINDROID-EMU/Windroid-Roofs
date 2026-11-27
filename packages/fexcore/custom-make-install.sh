#!/bin/bash
set -e

mkdir -p "$DESTDIR/$PREFIX/bin"
mkdir -p "$DESTDIR/$PREFIX/lib/wine/aarch64-unix"
mkdir -p "$DESTDIR/$PREFIX/lib/wine/aarch64-windows"
mkdir -p "$DESTDIR/$PREFIX/etc/fex-emu"

# 1. Copiar todos os binarios FEX
for b in FEX FEXInterpreter FEXServer FEXBash FEXGetConfig FEXOfflineCompiler FEXRootFSFetcher FEXpidof; do
    if [ -f "Bin/$b" ]; then
        cp -f "Bin/$b" "$DESTDIR/$PREFIX/bin/"
    elif [ -f "$b" ]; then
        cp -f "$b" "$DESTDIR/$PREFIX/bin/"
    fi
done

# Garantir FEXInterpreter como binario executavel real (clone do FEX)
if [ ! -f "$DESTDIR/$PREFIX/bin/FEXInterpreter" ] && [ -f "$DESTDIR/$PREFIX/bin/FEX" ]; then
    cp -f "$DESTDIR/$PREFIX/bin/FEX" "$DESTDIR/$PREFIX/bin/FEXInterpreter"
fi

if [ ! -f "$DESTDIR/$PREFIX/bin/FEX" ]; then
    echo "ERROR: FEX binary not found! Build failed to produce Bin/FEX."
    exit 1
fi

# 2. Copiar bibliotecas FEXCore (.so e .a)
if [ -f "FEXCore/Source/libFEXCore.so" ]; then
    cp -f "FEXCore/Source/libFEXCore.so" "$DESTDIR/$PREFIX/lib/"
    cp -f "FEXCore/Source/libFEXCore.so" "$DESTDIR/$PREFIX/lib/wine/aarch64-unix/"
fi
if [ -f "FEXCore/Source/libFEXCore.a" ]; then
    cp -f "FEXCore/Source/libFEXCore.a" "$DESTDIR/$PREFIX/lib/"
fi

# 3. Compilar libwow64fex.so e libarm64ecfex.so (UnixLib para Wine aarch64-unix)
UNIXLIB_SRC=""
for cand in "../Source/Windows/UnixLib/FEXUnixLib.cpp" "Source/Windows/UnixLib/FEXUnixLib.cpp" "$INIT_DIR/workdir/fexcore/Source/Windows/UnixLib/FEXUnixLib.cpp"; do
    if [ -f "$cand" ]; then
        UNIXLIB_SRC="$cand"
        break
    fi
done

if [ -n "$UNIXLIB_SRC" ]; then
    CLANG_BIN=""
    for cand in "$INIT_DIR/cache/android-ndk/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android"*"-clang++"; do
        if [ -x "$cand" ]; then
            CLANG_BIN="$cand"
            break
        fi
    done
    if [ -n "$CLANG_BIN" ]; then
        echo "Compilando FEX UnixLib com $CLANG_BIN..."
        "$CLANG_BIN" -std=c++20 -O2 -fPIC -shared \
            -include limits.h -include stdio.h -include unistd.h -include fcntl.h \
            -D"shm_open(name, oflag, mode)=open(name, oflag, mode)" \
            -D"shm_unlink(name)=unlink(name)" \
            -I"$(dirname "$UNIXLIB_SRC")" \
            "$UNIXLIB_SRC" \
            -o "$DESTDIR/$PREFIX/lib/wine/aarch64-unix/libwow64fex.so"
        cp -f "$DESTDIR/$PREFIX/lib/wine/aarch64-unix/libwow64fex.so" "$DESTDIR/$PREFIX/lib/wine/aarch64-unix/libarm64ecfex.so"
        cp -f "$DESTDIR/$PREFIX/lib/wine/aarch64-unix/libwow64fex.so" "$DESTDIR/$PREFIX/lib/"
        cp -f "$DESTDIR/$PREFIX/lib/wine/aarch64-unix/libarm64ecfex.so" "$DESTDIR/$PREFIX/lib/"
    fi
fi

# 4. Compilar DLLs WoW64/ARM64EC reais do FEX-2611 para Wine aarch64-windows
MINGW_BIN_DIR="$INIT_DIR/cache/mingw/bin"
FEX_SRC_DIR="$INIT_DIR/workdir/fexcore"

if [ -x "$MINGW_BIN_DIR/aarch64-w64-mingw32-clang++" ] && [ -f "$FEX_SRC_DIR/Data/CMake/toolchain_mingw.cmake" ]; then
    echo "Compilando wow64fex.dll real com aarch64-w64-mingw32..."
    BUILD_WOW64="$FEX_SRC_DIR/build_windows_wow64"
    rm -rf "$BUILD_WOW64"
    PATH="$MINGW_BIN_DIR:$PATH" cmake -S "$FEX_SRC_DIR" -B "$BUILD_WOW64" \
        -DCMAKE_TOOLCHAIN_FILE="$FEX_SRC_DIR/Data/CMake/toolchain_mingw.cmake" \
        -DMINGW_TRIPLE=aarch64-w64-mingw32 \
        -DCMAKE_AR="$MINGW_BIN_DIR/aarch64-w64-mingw32-ar" \
        -DCMAKE_RANLIB="$MINGW_BIN_DIR/aarch64-w64-mingw32-ranlib" \
        -DCMAKE_DLLTOOL="$MINGW_BIN_DIR/aarch64-w64-mingw32-dlltool" \
        -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_FEXCONFIG=FALSE \
        -DENABLE_LTO=FALSE \
        -DBUILD_TESTS=FALSE \
        -DBUILD_TESTING=FALSE \
        -DBUILD_THUNKS=FALSE \
        -DENABLE_ASSERTIONS=FALSE
    PATH="$MINGW_BIN_DIR:$PATH" cmake --build "$BUILD_WOW64" --target wow64fex -j"$(nproc)"
    cp -f "$BUILD_WOW64/Bin/libwow64fex.dll" "$DESTDIR/$PREFIX/lib/wine/aarch64-windows/wow64fex.dll"
    cp -f "$BUILD_WOW64/Bin/libwow64fex.dll" "$DESTDIR/$PREFIX/lib/wine/aarch64-windows/libwow64fex.dll"
fi

if [ -x "$MINGW_BIN_DIR/arm64ec-w64-mingw32-clang++" ] && [ -f "$FEX_SRC_DIR/Data/CMake/toolchain_mingw.cmake" ]; then
    echo "Compilando arm64ecfex.dll real com arm64ec-w64-mingw32..."
    BUILD_ARM64EC="$FEX_SRC_DIR/build_windows_arm64ec"
    rm -rf "$BUILD_ARM64EC"
    PATH="$MINGW_BIN_DIR:$PATH" cmake -S "$FEX_SRC_DIR" -B "$BUILD_ARM64EC" \
        -DCMAKE_TOOLCHAIN_FILE="$FEX_SRC_DIR/Data/CMake/toolchain_mingw.cmake" \
        -DMINGW_TRIPLE=arm64ec-w64-mingw32 \
        -DCMAKE_AR="$MINGW_BIN_DIR/arm64ec-w64-mingw32-ar" \
        -DCMAKE_RANLIB="$MINGW_BIN_DIR/arm64ec-w64-mingw32-ranlib" \
        -DCMAKE_DLLTOOL="$MINGW_BIN_DIR/arm64ec-w64-mingw32-dlltool" \
        -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_FEXCONFIG=FALSE \
        -DENABLE_LTO=FALSE \
        -DBUILD_TESTS=FALSE \
        -DBUILD_TESTING=FALSE \
        -DBUILD_THUNKS=FALSE \
        -DENABLE_ASSERTIONS=FALSE
    PATH="$MINGW_BIN_DIR:$PATH" cmake --build "$BUILD_ARM64EC" --target arm64ecfex -j"$(nproc)"
    cp -f "$BUILD_ARM64EC/Bin/libarm64ecfex.dll" "$DESTDIR/$PREFIX/lib/wine/aarch64-windows/arm64ecfex.dll"
    cp -f "$BUILD_ARM64EC/Bin/libarm64ecfex.dll" "$DESTDIR/$PREFIX/lib/wine/aarch64-windows/libarm64ecfex.dll"
fi

# 5. Criar FEXLoader launcher
cat << "LOADER_EOF" > "$DESTDIR/$PREFIX/bin/FEXLoader"
#!/bin/sh
export FEX_ROOTFS="${FEX_ROOTFS:-/data/data/com.windroid.emu/files/usr}"
export FEX_CONFIG_DIR="${FEX_CONFIG_DIR:-/data/data/com.windroid.emu/files/usr/etc/fex-emu}"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
export LD_LIBRARY_PATH="$SCRIPT_DIR/../lib:$SCRIPT_DIR/../lib/wine/aarch64-unix:/data/data/com.windroid.emu/files/usr/lib:${LD_LIBRARY_PATH:-}"

if [ "$1" = "--" ]; then
    shift
fi

FEX_BIN=""
if [ -x "$SCRIPT_DIR/FEX" ]; then
    FEX_BIN="$SCRIPT_DIR/FEX"
elif [ -x "$SCRIPT_DIR/FEXInterpreter" ]; then
    FEX_BIN="$SCRIPT_DIR/FEXInterpreter"
elif command -v FEX >/dev/null 2>&1; then
    FEX_BIN="$(command -v FEX)"
fi

if [ -z "$FEX_BIN" ] || [ ! -x "$FEX_BIN" ]; then
    for candidate in /data/data/com.windroid.emu/files/packages/FEXCore*/files/usr/bin/FEX \
                     /data/data/com.windroid.emu/files/packages/fexcore*/files/usr/bin/FEX \
                     /data/data/com.windroid.emu/files/usr/bin/FEX \
                     /data/data/com.windroid.emu/files/usr/bin/FEXInterpreter; do
        if [ -x "$candidate" ]; then
            FEX_BIN="$candidate"
            break
        fi
    done
fi

if [ -n "$FEX_BIN" ] && [ -x "$FEX_BIN" ]; then
    exec "$FEX_BIN" "$@"
else
    exec "$@"
fi
LOADER_EOF
chmod +x "$DESTDIR/$PREFIX/bin/FEXLoader"

cat << "CONF_EOF" > "$DESTDIR/$PREFIX/etc/fex-emu/Config.json"
{
  "Config": {
    "SilentLog": 1,
    "TSOEnabled": 1,
    "MultiBlock": 1,
    "X87ReducedPrecision": 1
  }
}
CONF_EOF

chmod -R 755 "$DESTDIR/$PREFIX/bin"
