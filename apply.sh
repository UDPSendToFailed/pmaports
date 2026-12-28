#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
OVERLAY_DIR="$SCRIPT_DIR/overlay"
BASE_COMMIT=$(tr -d '\r\n' < "$SCRIPT_DIR/BASE_COMMIT")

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

usage() {
	cat <<EOF
Usage: $0 [--check] [--force] [--checkout-base] [pmaports-dir]

Apply the gta2xlwifi (SM-T590) package overlay onto a postmarketOS/Nura
v26.12 pmaports checkout.

Options:
  --check          Dry-run; validate target and list directories to replace.
  --force          Allow applying to a pmaports tree with uncommitted changes.
  --checkout-base  Check out the pinned v26.12 base commit ($BASE_COMMIT)
                   before applying the overlay (requires clean git tree or --force).
  -h, --help       Show this help text.

If pmaports-dir is omitted, the path from 'pmbootstrap config aports' is used.
EOF
}

CHECK=0
FORCE=0
CHECKOUT_BASE=0
TARGET=""

while [ $# -gt 0 ]; do
	case "$1" in
	--check)
		CHECK=1
		;;
	--force)
		FORCE=1
		;;
	--checkout-base)
		CHECKOUT_BASE=1
		;;
	-h|--help)
		usage
		exit 0
		;;
	-*)
		echo "error: unknown option: $1" >&2
		usage >&2
		exit 1
		;;
	*)
		if [ -n "$TARGET" ]; then
			echo "error: multiple target directories specified" >&2
			usage >&2
			exit 1
		fi
		TARGET="$1"
		;;
	esac
	shift
done

if [ -z "$TARGET" ]; then
	if ! command -v pmbootstrap >/dev/null 2>&1; then
		echo "error: pmaports-dir not given and pmbootstrap is not in PATH" >&2
		exit 1
	fi
	TARGET=$(pmbootstrap config aports)
fi

if [ ! -f "$TARGET/pmaports.cfg" ] || [ ! -d "$TARGET/device/community" ]; then
	echo "error: '$TARGET' does not look like a pmaports checkout" >&2
	exit 1
fi

if [ "$CHECKOUT_BASE" -eq 1 ] && [ ! -d "$TARGET/.git" ]; then
	echo "error: --checkout-base requires '$TARGET' to be a git checkout" >&2
	exit 1
fi

CHANNEL=$(awk -F= '/^channel=/{print $2; exit}' "$TARGET/pmaports.cfg")
if [ "$CHANNEL" != "v26.12" ] && [ "$CHECKOUT_BASE" -eq 0 ] && [ "$FORCE" -eq 0 ]; then
	echo "error: target channel is '${CHANNEL:-unknown}', expected 'v26.12' (use --checkout-base or --force)" >&2
	exit 1
fi

if [ -d "$TARGET/.git" ] && [ "$FORCE" -eq 0 ]; then
	DIRTY=$(git -C "$TARGET" status --porcelain)
	if [ -n "$DIRTY" ]; then
		echo "error: target pmaports tree has uncommitted changes (use --force to override)" >&2
		exit 1
	fi
fi

if [ "$CHECK" -eq 1 ]; then
	echo "Dry-run: target=$TARGET (channel=${CHANNEL:-unknown}, base=$BASE_COMMIT)"
	[ "$CHECKOUT_BASE" -eq 1 ] && echo "  would run: git -C $TARGET checkout $BASE_COMMIT"
	for pkg in $PKGS; do
		if [ ! -d "$OVERLAY_DIR/$pkg" ]; then
			echo "error: missing overlay dir: $OVERLAY_DIR/$pkg" >&2
			exit 1
		fi
		echo "  would replace: $TARGET/$pkg"
	done
	exit 0
fi

if [ "$CHECKOUT_BASE" -eq 1 ]; then
	echo "Checking out base commit $BASE_COMMIT in $TARGET"
	if [ "$FORCE" -eq 1 ]; then
		git -C "$TARGET" checkout -f "$BASE_COMMIT"
	else
		git -C "$TARGET" checkout "$BASE_COMMIT"
	fi
fi

for pkg in $PKGS; do
	if [ ! -d "$OVERLAY_DIR/$pkg" ]; then
		echo "error: missing overlay dir: $OVERLAY_DIR/$pkg" >&2
		exit 1
	fi
	mkdir -p "$TARGET/$(dirname "$pkg")"
	rm -rf "$TARGET/$pkg"
	cp -a "$OVERLAY_DIR/$pkg" "$TARGET/$pkg"
	echo "applied: $pkg"
done

cat <<EOF

Overlay applied to $TARGET.

Next steps (first-time setup):
  pmbootstrap init
    - Channel:      systemd-v26.12
    - Vendor:       qcom
    - Codename:     msm8953
    - UI:           plasma-mobile
  pmbootstrap build --force --arch=aarch64 \\
    device-qcom-msm8953 \\
    firmware-qcom-msm8953 \\
    linux-postmarketos-qcom-msm8953 \\
    soc-qcom-msm8953 \\
    postmarketos-ui-plasma-mobile \\
    ffmpeg libcamera mesa plasma-mobile
  pmbootstrap install --add=soc-qcom-msm8953-gnss

See README.md for details and known limitations.
EOF
