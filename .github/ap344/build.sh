#!/bin/sh
# Build the Aruba AP-344 images. The GitHub workflow runs this script. On a PC,
# run it the same way from a clean checkout:
#   .github/ap344/build.sh <output directory>
set -eu

out=$1
cd "$(git rev-parse --show-toplevel)"

# Feeds at fixed commits, for LuCI.
cp .github/ap344/feeds.conf feeds.conf
./scripts/feeds update -a
./scripts/feeds install luci

cp .github/ap344/config.seed .config
make defconfig

make -j"$(nproc)" download
# On an error, build again with one job and full output, to show the error.
make -j"$(nproc)" || make -j1 V=s

mkdir -p "$out"
cp bin/targets/bcm4908/generic/*aruba_ap-344* \
	bin/targets/bcm4908/generic/*.manifest \
	bin/targets/bcm4908/generic/*.buildinfo "$out/"
cd "$out"
sha256sum -- * > sha256sums
cat sha256sums
