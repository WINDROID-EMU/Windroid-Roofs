PKG_VER=2025.1
SRC_URL=https://www.x.org/releases/individual/proto/xorgproto-$PKG_VER.tar.xz
CONFIGURE_ARGS="--host=$TOOLCHAIN_TRIPLE host_alias=$TOOLCHAIN_TRIPLE"
DEPENDENCIES="xorg-utils-macros"
