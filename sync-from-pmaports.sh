#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
OVERLAY_DIR="$SCRIPT_DIR/overlay"

PKGS="
device/community/device-qcom-msm8953
device/community/firmware-qcom-msm8953
device/community/linux-postmarketos-qcom-msm8953
device/community/soc-qcom-msm8953
main/postmarketos-ui-plasma-mobile
temp/ffmpeg
temp/libcamera
temp/mesa
temp/plasma-mobile
"

if [ $# -ne 1 ]; then
	echo "Usage: $0 <pmaports-dir>" >&2
	exit 1
fi

SRC="$1"
if [ ! -f "$SRC/pmaports.cfg" ]; then
	echo "error: '$SRC' does not look like a pmaports checkout" >&2
	exit 1
fi

for pkg in $PKGS; do
	if [ ! -d "$SRC/$pkg" ]; then
		echo "error: missing directory in source: $SRC/$pkg" >&2
		exit 1
	fi
	mkdir -p "$OVERLAY_DIR/$(dirname "$pkg")"
	rm -rf "$OVERLAY_DIR/$pkg"
	cp -a "$SRC/$pkg" "$OVERLAY_DIR/$pkg"
	echo "synced: $pkg"
done
