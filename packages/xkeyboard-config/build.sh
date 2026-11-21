PKG_VER=2.41
SRC_URL=https://www.x.org/releases/individual/data/xkeyboard-config/xkeyboard-config-$PKG_VER.tar.xz
MESON_ARGS="-Dxkb-base=$PREFIX/share/X11/xkb -Dcompat-rules=true -Dxorg-rules-symlinks=false"
