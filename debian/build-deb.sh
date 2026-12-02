#!/usr/bin/env bash
set -euo pipefail

# Helper to build a Debian package (.deb) directly
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PKG_VER="1.1.4"
ARCH=$(dpkg --print-architecture 2>/dev/null || uname -m)
if [ "$ARCH" = "x86_64" ]; then ARCH="amd64"; fi

TARGET_DIR="$ROOT_DIR/build/debian/cloudflare-warp-gui_${PKG_VER}_${ARCH}"
rm -rf "$TARGET_DIR"
mkdir -p "$TARGET_DIR/DEBIAN"
mkdir -p "$TARGET_DIR/usr/bin"
mkdir -p "$TARGET_DIR/usr/share/applications"
mkdir -p "$TARGET_DIR/usr/share/icons/hicolor/scalable/apps"
mkdir -p "$TARGET_DIR/usr/share/polkit-1/rules.d"

# Ensure binary is built
"$ROOT_DIR/bin/build"

# Copy files
install -m755 "$ROOT_DIR/build/warpman" "$TARGET_DIR/usr/bin/warpman"
install -m644 "$ROOT_DIR/pkgbuild/warpman.desktop" "$TARGET_DIR/usr/share/applications/warpman.desktop"
install -m644 "$ROOT_DIR/pkgbuild/warpman.svg" "$TARGET_DIR/usr/share/icons/hicolor/scalable/apps/warpman.svg"
install -m644 "$ROOT_DIR/pkgbuild/10-warpman.rules" "$TARGET_DIR/usr/share/polkit-1/rules.d/10-warpman.rules"

# Write control file
cat <<EOF > "$TARGET_DIR/DEBIAN/control"
Package: cloudflare-warp-gui
Version: ${PKG_VER}
Section: net
Priority: optional
Architecture: ${ARCH}
Maintainer: SanthoshKumar G <gskumar25792@gmail.com>
Depends: libc6, libqt6core6t64 | libqt6core6, libqt6gui6t64 | libqt6gui6, libqt6widgets6t64 | libqt6widgets6, libqt6dbus6t64 | libqt6dbus6, libqt6quick6, libqt6quickcontrols2-6, qml6-module-qtquick, qml6-module-qtquick-window, qml6-module-qtquick-controls, qml6-module-qtquick-layouts, qml6-module-qtquick-templates, qml6-module-qtqml-models, qml6-module-qtqml-workerscript, qml6-module-qt-labs-platform
Provides: warpman
Conflicts: warpman
Replaces: warpman
Description: Desktop manager for Cloudflare WARP
 A fast, keyboard-driven desktop manager for Cloudflare WARP on Linux.
EOF

dpkg-deb --build --root-owner-group "$TARGET_DIR" "$ROOT_DIR/build/cloudflare-warp-gui_${PKG_VER}_${ARCH}.deb"
echo "Generated: $ROOT_DIR/build/cloudflare-warp-gui_${PKG_VER}_${ARCH}.deb"
