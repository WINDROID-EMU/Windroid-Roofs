PKG_VER=2611
PKG_CATEGORY="FEXCore"
PKG_PRETTY_NAME="FEXCore"
PKG_DOWNLOADABLE=1

GIT_URL=https://github.com/FEX-Emu/FEX
GIT_COMMIT=FEX-2611
GIT_SUBMODULES="External/fmt External/range-v3 External/unordered_dense External/xxhash External/cephes External/SoftFloat-3e External/tiny-json Source/Common/cpp-optparse External/zydis External/vixl External/drm-headers External/rpmalloc"
CMAKE_ARGS="-DCMAKE_TOOLCHAIN_FILE=$INIT_DIR/cache/android-ndk/build/cmake/android.toolchain.cmake -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-$ANDROID_SDK -DCMAKE_BUILD_TYPE=Release -DBUILD_FEXCONFIG=FALSE -DENABLE_LTO=FALSE -DENABLE_FEX_ALLOCATOR=FALSE -DENABLE_JEMALLOC_GLIBC_ALLOC=FALSE -DBUILD_TESTS=FALSE -DBUILD_TESTING=FALSE -DBUILD_THUNKS=FALSE -DENABLE_ASSERTIONS=FALSE -DANDROID_STL=c++_shared"
BLACKLIST_ARCH=x86_64
