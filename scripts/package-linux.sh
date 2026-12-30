#!/usr/bin/env sh
# Packs a release binary as SuperRevin-Linux.tar.gz and, where dpkg-deb exists, as SuperRevin-Linux.deb.
#   sh scripts/package-linux.sh target/release/revin dist
set -e
root="$(dirname "$0")/.."
binary="${1:-target/release/revin}"
out="${2:-dist}"
version=$(sed -n 's/^version = "\(.*\)"/\1/p' "$root/Cargo.toml" | head -n 1)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$out"

licenses() {
    cp "$root/assets/models/LICENSE" "$1/LICENSE-models.txt"
    cp "$root/assets/FLUENT-ICONS-LICENSE" "$1/LICENSE-fluent-icons.txt"
    cp "$root/assets/LUCIDE-ANIMATED-LICENSE" "$1/LICENSE-lucide-animated.txt"
    cp "$root/assets/MATERIAL-ICON-THEME-LICENSE" "$1/LICENSE-material-icon-theme.txt"
    cp "$root/assets/TONAL-LICENSE" "$1/LICENSE-tonal.txt"
    chmod 644 "$1"/LICENSE-*
}

mkdir "$work/tar"
install -m 755 "$binary" "$work/tar/superrevin"
install -m 644 "$root/scripts/revin.desktop" "$work/tar/superrevin.desktop"
install -m 644 "$root/assets/revin.png" "$work/tar/superrevin.png"
licenses "$work/tar"
tar -czf "$out/SuperRevin-Linux.tar.gz" --owner=0 --group=0 -C "$work/tar" .

command -v dpkg-deb >/dev/null || exit 0
deb="$work/deb"
mkdir -p "$deb/DEBIAN" "$deb/usr/bin" "$deb/usr/share/applications" "$deb/usr/share/doc/superrevin" \
    "$deb/usr/share/icons/hicolor/256x256/apps"
install -m 755 "$binary" "$deb/usr/bin/superrevin"
install -m 644 "$root/scripts/revin.desktop" "$deb/usr/share/applications/superrevin.desktop"
install -m 644 "$root/assets/revin.png" "$deb/usr/share/icons/hicolor/256x256/apps/superrevin.png"
licenses "$deb/usr/share/doc/superrevin"
# The t64 names come first: on newer systems another package claims to be libasound2.
cat > "$deb/DEBIAN/control" <<CONTROL
Package: superrevin
Version: $version
Architecture: $(dpkg --print-architecture)
Maintainer: HaydernCenterpoint <179219135+HaydernCenterpoint@users.noreply.github.com>
Section: devel
Priority: optional
Depends: libc6 (>= 2.35), libasound2t64 | libasound2, libssl3t64 | libssl3, libxcb1, libxcb-xkb1, libxkbcommon0, libxkbcommon-x11-0, curl, git
Recommends: libvulkan1, mesa-vulkan-drivers
Homepage: https://github.com/HaydernCenterpoint/SuperRevin
Description: Desktop app for coding agents
 An unofficial native client for Devin. It also runs other agents and your own model.
CONTROL
chmod 755 "$work/deb" "$deb/DEBIAN"
dpkg-deb --build --root-owner-group "$deb" "$out/SuperRevin-Linux.deb" >/dev/null
