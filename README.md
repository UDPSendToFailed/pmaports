# UDPSendToFailed/pmaports (gta2xlwifi v26.12 overlay)

Standalone `pmaports` package overlay for the **Samsung Galaxy Tab A 10.5 Wi-Fi (2018)** (`SM-T590`, `gta2xlwifi`, `SDA450`, rev 5) running postmarketOS/Nura **`v26.12`** (systemd, Plasma Mobile `6.8.4`, Linux `7.3.0-msm8953`).

Instead of distributing a full fork of `pmaports`, this repository contains only the 9 modified package directories. `apply.sh` overlays them onto a standard `v26.12` `pmaports` checkout (required because `pmbootstrap 3.13.x` only reads a single `config.aports` path in `pmb/core/pkgrepo.py`).

## Companion Repositories

| Repository | Branch / Pin | Purpose |
|---|---|---|
| [`UDPSendToFailed/linux`](https://github.com/UDPSendToFailed/linux) | `gta2xlwifi/7.3` (`3fa472d394325`) | Kernel, DTS, peripheral drivers, S2idle/MPM, Venus, QRTR, WCNSS, `wcn36xx` |
| [`UDPSendToFailed/mesa`](https://github.com/UDPSendToFailed/mesa) | `gta2xlwifi/a5xx` (`ff2854dcc18`) | Adreno 506 UBWC 1.0, `fd_autotune`, `hbb=14`, `zsbuf_cpp` fix |
| [`UDPSendToFailed/firmware-samsung-gta2xlwifi`](https://github.com/UDPSendToFailed/firmware-samsung-gta2xlwifi) | `232fc3f89d78f` | `WCNSS_qcom_wlan_nv.bin` |

## Included Packages

Pinned against `pmaports` `v26.12` base commit `c1ee6478d9693db31d447423e9202990924b6336` (stored in `BASE_COMMIT`).

| Overlay Path | Version | Changes |
|---|---|---|
| `device/community/device-qcom-msm8953` | `16-r4` | `gta2xlwifi` USB runtime PM udev rule, `ExecCondition` skip for `msm-modem-uim-selection`/`ModemManager` |
| `device/community/firmware-qcom-msm8953` | `5-r1` | Adds `gta2xlwifi` Wi-Fi NV firmware |
| `device/community/linux-postmarketos-qcom-msm8953` | `7.3.0-r22` | Points `_commit` at `UDPSendToFailed/linux` + enables `QCOM_MPM`, `QCOM_RPM_MASTER_STATS`, `PM_DEBUG` |
| `device/community/soc-qcom-msm8953` | `22-r6` | `samsung-gta2xl` UCM2 profile, `GSK_RENDERER=gl`, Firefox/mpv Venus defaults, TuneD overrides, opt-in `soc-qcom-msm8953-gnss` bridge |
| `main/postmarketos-ui-plasma-mobile` | `6-r12` | `ConditionEnvironment=DISPLAY` drop-ins for `gmenudbusmenuproxy` and `xembedsniproxy` |
| `temp/ffmpeg` | `9.1-r3` | `v4l2-drmprime` export, unset-timebase fallback, aligned-height encoder copy |
| `temp/libcamera` | `99990.8.0-r2` | `s5k4h5yc` / `s5k5e3yx` SoftISP YAML black-level configs |
| `temp/mesa` | `26.3.2-r10` | `freedreno` A5xx UBWC 1.0 + fixes (exported from `UDPSendToFailed/mesa`) |
| `temp/plasma-mobile` | `6.8.4-r3` | Fixes `XDG_VTNR=tty1` typo to `XDG_VTNR=1` |

Each directory under `overlay/` retains the license declared in its own `APKBUILD`.

## Quick Start

Requires `pmbootstrap` `>= 3.11.0`.

```sh
# 1. Clone a standard v26.12 pmaports tree (or use the one pmbootstrap manages)
git clone --branch v26.12 https://gitlab.nura.eco/nura/pmaports.git pmaports

# 2. Clone this overlay and apply it (checks out the exact tested v26.12 base commit)
git clone https://github.com/UDPSendToFailed/pmaports.git gta2xlwifi-pmaports
./gta2xlwifi-pmaports/apply.sh --checkout-base ./pmaports

# 3. Point pmbootstrap at the patched tree and configure
pmbootstrap config aports "$(realpath ./pmaports)"
pmbootstrap init
# Select: channel=systemd-v26.12, vendor=qcom, codename=msm8953, ui=plasma-mobile

# 4. Build the overlaid packages
pmbootstrap build --force \
  device-qcom-msm8953 \
  firmware-qcom-msm8953 \
  linux-postmarketos-qcom-msm8953 \
  soc-qcom-msm8953 \
  postmarketos-ui-plasma-mobile \
  ffmpeg libcamera mesa plasma-mobile

# 5. Build the image (soc-qcom-msm8953-gnss has no install_if so phones stay unaffected)
pmbootstrap install --add=soc-qcom-msm8953-gnss
```

Use `./apply.sh --check [pmaports-dir]` to dry-run before modifying a checkout.

Note: `soc-qcom-msm8953-tuned`, `-firefox`, `-mpv`, `-gpu`, and `-ucm` install automatically via `install_if`.

## Flashing Notes (SM-T590)

- The bootloader uses Odin/Download mode rather than fastboot. Flashing `userdata` (`/dev/block/mmcblk0p47`) from TWRP with `adb push` works reliably; for images over ~3 GiB, split into `<= 2 GiB` chunks to avoid `adb exec-in` truncation.
- `msm-firmware-loader` extracts proprietary firmware (`adreno`, `adsp`, `wcnss`, `venus`, `mpss`) from the existing vendor/modem partitions at boot.

## Status Summary (Tested on `7.3.0-msm8953 #23`)

- **Working**: HX8279 display (UBWC 1.0 scanout), FTS1BA90A touch, USB networking, USB-C OTG host mode (incl. Type-C Rp charging limit), `s2mu004` charging/fuel gauge, quad `TFA9896` speakers, `RT5665` headphones & dual DMICs, `wcn36xx` Wi-Fi (2.4/5 GHz, WPA2/WPA3 PMF), Bluetooth 4.2 LE HID, `lsm6dsl` auto-rotation, `yas539`, `cm3323`, `KTD2692` rear flash, Hall lid sensor (`wakeup-source`), microSD, zero-copy Venus decode (Firefox 161, mpv) & aligned/unaligned encode (FFmpeg), `mpss` GNSS + `qmi-gnss-bridge` + GeoClue (11 SVs tracked outdoors at 34-41 dB-Hz), `s2idle` / `vmin` (`99.994%` residency over 10h 38m suspend, ~0.28%/h on 7300 mAh cell).
- **Known gaps / quirks**:
  - Outdoor full 3D GPS coordinate fix not yet confirmed (only 90 s porch run so far).
  - Camera image quality is washed out/noisy (`libcamera` lacks `s5k4h5yc`/`s5k5e3yx` sensor helpers/CCM); rear `dw9807` AF works via `v4l2-ctl` only.
  - Occasional `PBL boot timed out` (`-110`) on rapid `1 s` `remoteproc0` stop/start stress cycling; `ipa` pipe reset times out (~8 s) on `remoteproc0` stop.
  - `hevc_v4l2m2m` emits decode error flags on some `x265` streams (self-encoded HEVC decodes cleanly).
  - Screen-on `system-pc` idle is disabled (`min-residency-us = 10s`); `irq-qcom-mpm` does not program `vMPM` wake timers.
  - Waking with `KEY_POWER` from manual suspend while screen was on passes the press through to PowerDevil (flashes screen off once).
  - Wall-charger (`>500 mA`), headset mic, and BT A2DP audio are untested.
  - `qbootctl.service` fails (expected on non-A/B Samsung bootloader); `pca953x 12-0020` `-6` (unpopulated on rev 5).
  - Clean from-scratch `pmbootstrap install --zap` was last run at `r13`; re-verification on `r22`/`r4`/`r12` is pending.

## Updating the Overlay

After modifying any of the 9 packages in a local `pmaports` checkout:

```sh
./sync-from-pmaports.sh /path/to/pmaports
git diff
```
