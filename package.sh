#!/usr/bin/env bash
# Linux-friendly replacement for the makefile's debs/cydia_*.deb target.
# Uses fakeroot + dpkg-deb instead of sudo + macOS stat/date. Run from repo root.
set -e
cd "$(dirname "$0")"

version=$(./version.sh)
methods="copy file rred"

rm -rf _
mkdir -p _/var/lib/cydia

mkdir -p _/etc/apt/apt.conf.d _/etc/apt/preferences.d
cp -a Trusted.gpg _/etc/apt/trusted.gpg.d
cp -a Sources.list _/etc/apt/sources.list.d

mkdir -p _/usr/libexec
cp -a Library _/usr/libexec/cydia
cp -a sysroot/usr/bin/du _/usr/libexec/cydia
cp -a cfversion _/usr/libexec/cydia
cp -a setnsfpn _/usr/libexec/cydia
cp -a cydo _/usr/libexec/cydia

mkdir -p _/Library
cp -a LaunchDaemons _/Library/LaunchDaemons

mkdir -p _/Applications
cp -a MobileCydia.app _/Applications/Cydia.app
rm -rf _/Applications/Cydia.app/*.lproj
cp -a MobileCydia _/Applications/Cydia.app/Cydia

for meth in bzip2 gzip lzma gpgv http https store $methods; do
    ln -s Cydia _/Applications/Cydia.app/"${meth}"
done

# copy generated (copied-through) images over the app bundle
cd MobileCydia.app
find . -name '*.png' -exec cp -af ../Images/MobileCydia.app/{} ../_/Applications/Cydia.app/{} ';'
cd ..

mkdir -p _/Applications/Cydia.app/Sources
ln -s /usr/share/bigboss/icons/bigboss.png _/Applications/Cydia.app/Sources/apt.bigboss.us.com.png
mkdir -p _/Applications/Cydia.app/Sections
ln -s /usr/share/bigboss/icons/planetiphones.png _/Applications/Cydia.app/Sections/"Planet-iPhones Mods.png"

mkdir -p _/DEBIAN
./control.sh cydia.control _ >_/DEBIAN/control
cp -a preinst postinst _/DEBIAN/

# Build under fakeroot so files are owned by root:root, cydo is setuid root.
mkdir -p debs
fakeroot bash -c '
  set -e
  chown -R 0:0 _
  chmod 6755 _/usr/libexec/cydia/cydo
  dpkg-deb -Zxz -b _ "debs/cydia_'"${version}"'_iphoneos-arm.deb"
'
ln -sf "debs/cydia_${version}_iphoneos-arm.deb" Cydia.deb
ls -la "debs/cydia_${version}_iphoneos-arm.deb"
