#!/usr/bin/env bash
# Build a rootless (/var/jb) Cydia .deb for nostalgia use: browse/search repos + fake installs.
# No setuid cydo, no stash, no LaunchDaemons — just the app. Uses fakeroot + dpkg-deb.
set -e
cd "$(dirname "$0")"

version=$(./version.sh)
methods="copy file rred"
root=_rootless
deb="debs/cydia_${version}_iphoneos-arm64.deb"

rm -rf "$root"
mkdir -p "$root/var/jb/Applications"

# app bundle + the arm64 Cydia binary
cp -a MobileCydia.app "$root/var/jb/Applications/Cydia.app"
# keep *.lproj in the bundle (self-contained: no separate cydia-lproj package) so UCLocalize works
cp -a MobileCydia "$root/var/jb/Applications/Cydia.app/Cydia"

# rootless: re-sign with minimal entitlements (the rootful set gets AMFI-killed on Dopamine)
ldid -S"$PWD/rootless-entitlements.xml" "$root/var/jb/Applications/Cydia.app/Cydia"

# apt fetch methods: symlinks Cydia dispatches on by argv[0] (Dir::Bin::Methods points here)
for meth in bzip2 gzip lzma gpgv http https store $methods; do
    ln -sf Cydia "$root/var/jb/Applications/Cydia.app/${meth}"
done

# copied-through images over the bundle
( cd MobileCydia.app && find . -name '*.png' -exec cp -af "../Images/MobileCydia.app/{}" "../$root/var/jb/Applications/Cydia.app/{}" ';' )

# control (rootless: iphoneos-arm64, no rootful deps/conflicts)
mkdir -p "$root/DEBIAN"
installed_size=$(du -s "$root" | cut -f1)
cat > "$root/DEBIAN/control" <<EOF
Package: cydia
Name: Cydia Lite
Priority: optional
Section: Packaging
Maintainer: Jay Freeman (saurik) <saurik@saurik.com>
Architecture: iphoneos-arm64
Version: ${version}
Installed-Size: ${installed_size}
Description: graphical iPhone front-end for APT -- rootless nostalgia build
 Browse packages, sources and search work; installs are simulated (no dpkg).
Author: Jay Freeman (saurik) <saurik@saurik.com>
Depiction: http://cydia.saurik.com/info/cydia/
Tag: purpose::uikit, role::enduser
EOF

# postinst: register the app icon with SpringBoard on rootless
cat > "$root/DEBIAN/postinst" <<'EOF'
#!/bin/sh
if [ "$1" = configure ]; then
    if [ -x /var/jb/usr/bin/uicache ]; then
        /var/jb/usr/bin/uicache -p /var/jb/Applications/Cydia.app || uicache -p /var/jb/Applications/Cydia.app || true
    else
        uicache -p /var/jb/Applications/Cydia.app 2>/dev/null || true
    fi
fi
exit 0
EOF
chmod 0755 "$root/DEBIAN/postinst"

# postrm: refresh SpringBoard icon cache on removal
cat > "$root/DEBIAN/postrm" <<'EOF'
#!/bin/sh
uicache -a 2>/dev/null || true
exit 0
EOF
chmod 0755 "$root/DEBIAN/postrm"

mkdir -p debs
fakeroot bash -c '
  set -e
  chown -R 0:0 "'"$root"'"
  dpkg-deb -Zxz -b "'"$root"'" "'"$deb"'"
'
ln -sf "$deb" Cydia-rootless.deb
echo "built $deb"
dpkg-deb -I "$deb" | sed -n "1,20p"
