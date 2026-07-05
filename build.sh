#!/usr/bin/env bash
# Reproducible Cydia (MobileCydia arm64) build using the Theos toolchain on WSL/Linux.
# Assumes ~/theos with iPhoneOS16.5.sdk + toolchain/linux, and a populated sysroot/ + submodules.
set -e
cd "$(dirname "$0")"
TC=$HOME/theos/toolchain/linux/iphone/bin
SDK=$HOME/theos/sdks/iPhoneOS16.5.sdk
mkdir -p tcshim; printf "#!/bin/sh\nexit 0\n" > tcshim/dsymutil; chmod +x tcshim/dsymutil
PATH="$PWD/tcshim:$TC:$PATH" make "$@" \
  gxx="$TC/clang++ -target arm64-apple-ios7.0" \
  sdk="$SDK" mac=/nonexistent SHELL=/bin/bash
