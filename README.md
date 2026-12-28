# gta2xlwifi pmaports overlay

Package overlay for the Samsung Galaxy Tab A 10.5 Wi-Fi 2018 (`SM-T590`, `gta2xlwifi`, `SDA450`, rev 5) running postmarketOS / Nura `v26.12` (systemd, Plasma Mobile `6.8.4`, Linux `7.3.0-msm8953`).

`pmbootstrap 3.13.x` reads a single `config.aports` path in `pmb/core/pkgrepo.py`. This repository keeps only the 9 modified package directories and applies them onto a standard `v26.12` `pmaports` checkout via `apply.sh`.

## Companion Repositories

| Repository | Branch | Commit | Scope |
|---|---|---|---|
| [`UDPSendToFailed/linux`](https://github.com/UDPSendToFailed/linux) | `gta2xlwifi/7.3` | `b2bad95dcca00` | Kernel, DTS, peripheral drivers, s2idle/MPM, Venus, CAMSS VFE40, QRTR, WCNSS, `wcn36xx` |
| [`UDPSendToFailed/mesa`](https://github.com/UDPSendToFailed/mesa) | `gta2xlwifi/a5xx` | `ff2854dcc18` | Adreno 506 UBWC 1.0, `fd_autotune`, `hbb=14`, `zsbuf_cpp` fix |
| [`UDPSendToFailed/firmware-samsung-gta2xlwifi`](https://github.com/UDPSendToFailed/firmware-samsung-gta2xlwifi) | default | `232fc3f89d78f` | `WCNSS_qcom_wlan_nv.bin` |

## Included Packages

Pinned against `pmaports` `v26.12` base commit `c1ee6478d9693db31d447423e9202990924b6336` (stored in `BASE_COMMIT`).

| Overlay Path | Version | Changes |
|---|---|---|
| `device/community/device-qcom-msm8953` | `16-r4` | USB runtime PM udev rule and `ExecCondition` skip for `msm-modem-uim-selection` and `ModemManager`, gated on `samsung,gta2xlwifi` |
| `device/community/firmware-qcom-msm8953` | `5-r1` | Adds `gta2xlwifi` Wi-Fi NV firmware |
| `device/community/linux-postmarketos-qcom-msm8953` | `7.3.0-r27` | Pins `UDPSendToFailed/linux` and enables `QCOM_MPM`, `QCOM_RPM_MASTER_STATS`, `PM_DEBUG` |
| `device/community/soc-qcom-msm8953` | `22-r6` | `samsung-gta2xl` UCM2 profile, `GSK_RENDERER=gl`, Firefox and `mpv` Venus defaults, TuneD overrides, opt-in `soc-qcom-msm8953-gnss` |
| `main/postmarketos-ui-plasma-mobile` | `6-r12` | `ConditionEnvironment=DISPLAY` drop-ins for `gmenudbusmenuproxy` and `xembedsniproxy` |
| `temp/ffmpeg` | `9.1-r3` | `v4l2-drmprime` export, unset-timebase fallback, aligned-height encoder row copy |
| `temp/libcamera` | `99990.8.0-r5` | `qcom-vfe40` HW ISP pipeline and IPA, Chromatix `0x0309` tuning, `SensorTimestamp`, `ExposureTime` in microseconds |
| `temp/mesa` | `26.3.2-r10` | `freedreno` A5xx UBWC 1.0 and fixes exported from `UDPSendToFailed/mesa` |
| `temp/plasma-mobile` | `6.8.4-r3` | Fixes `XDG_VTNR=tty1` typo to `XDG_VTNR=1` |

Each directory under `overlay/` keeps the license declared in its own `APKBUILD`.

## Setup and Build

Requires `pmbootstrap >= 3.11.0`.

```sh
git clone --branch v26.12 https://gitlab.nura.eco/nura/pmaports.git pmaports
git clone https://github.com/UDPSendToFailed/pmaports.git gta2xlwifi-pmaports
./gta2xlwifi-pmaports/apply.sh --checkout-base ./pmaports

pmbootstrap config aports "$(realpath ./pmaports)"
pmbootstrap init
# channel=systemd-v26.12, vendor=qcom, codename=msm8953, ui=plasma-mobile

pmbootstrap build --force --arch=aarch64 \
  device-qcom-msm8953 \
  firmware-qcom-msm8953 \
  linux-postmarketos-qcom-msm8953 \
  soc-qcom-msm8953 \
  postmarketos-ui-plasma-mobile \
  ffmpeg libcamera mesa plasma-mobile

pmbootstrap install --add=soc-qcom-msm8953-gnss
```

Use `./apply.sh --check [pmaports-dir]` for a dry run. `--arch=aarch64` is required on `x86_64` hosts so `plasma-mobile`, `libcamera`, and `postmarketos-ui-plasma-mobile` do not build for `x86_64`. `soc-qcom-msm8953-tuned`, `-gpu`, and `-ucm` install via `install_if` in the default image. `-firefox` and `-mpv` install via `install_if` once `firefox` and `mpv` are added. `soc-qcom-msm8953-gnss` has no `install_if` so cellular `msm8953` phones stay unaffected. After first boot, run `sudo systemctl enable --now qmi-gnss-bridge.service` to enable the GNSS bridge (disabled by default preset).

If `abuild` fails fetching the kernel tarball with `HTTP/1.1 429 Too Many Requests` from `codeload.github.com`, retry later or stage an identical archive into `cache_distfiles/` from a clone of `UDPSendToFailed/linux` using `git archive --format=tar --prefix="linux-<commit>/" <commit> | gzip -n -6` (matches the pinned SHA-512).

### Flashing (`SM-T590`)

- Bootloader uses Odin / Download mode rather than fastboot.
- Flash `userdata` (`/dev/block/mmcblk0p47`) from TWRP with `adb push`. TWRP `/tmp` is ~`1.3 GiB`, so push in `<= 1000 MiB` chunks, `dd` each chunk with `seek=`, delete `/tmp/c.img`, and verify the full-image `sha256sum`.
- `msm-firmware-loader` extracts `adreno`, `adsp`, `wcnss`, `venus`, and `mpss` blobs from the existing vendor and modem partitions at boot.

## Hardware Checklist

- [x] Display (`HX8279`, `1200x1920`, `AR30` UBWC 1.0 scanout, backlight control)
- [x] Touchscreen (`FTS1BA90A`)
- [x] GPU (`Adreno 506`, `FD506`, UBWC 1.0 for 32bpp RGB and 1010102, `hbb=14`)
- [x] USB gadget networking (`172.16.42.1`, runtime PM `auto` unplugged)
- [x] USB-C OTG host mode (hub, `r8152` Ethernet, `usb-storage`, USB audio, C-to-C sourcing)
- [x] Charging and fuel gauge (`s2mu004`, fixed-point `RSOC` scaling, Type-C Rp 500/1500/2000 mA)
- [x] Speakers (4x `TFA9896` over `QUATERNARY_MI2S_RX` / `sec_mi2s`)
- [x] Headphones and dual DMICs (`RT5665` over `QUINARY_MI2S_RX/TX`, stereo playback verified)
- [x] Wi-Fi (`wcn36xx`, 2.4/5 GHz, WPA2/WPA3 SAE and 802.11w PMF)
- [x] Bluetooth 4.2 LE HID (paired mouse and keyboard over `uhid`, GATT battery level)
- [x] Sensors (`lsm6dsl` accel/gyro auto-rotation, `yas539` magnetometer, `cm3323` light)
- [x] Rear LED flash (`KTD2692`, `gpio36`, `/sys/class/leds/led`)
- [x] Hall lid sensor (`SW_LID`, `gpio44`, `wakeup-source` from `vmin`)
- [x] microSD card slot
- [x] Hardware video decode (`qcom-venus`, zero-copy `DRM_PRIME` in `mpv` and Firefox)
- [x] Hardware video encode (`qcom-venus`, H.264/HEVC/VP8 in FFmpeg and GStreamer up to `1080p30`)
- [x] Rear and front cameras (`s5k4h5yc` 8 MP, `s5k5e3yx` 5 MP, `dw9807` VCM, VFE40 hardware ISP `NV12` `30 fps`, BLC, `13x10` LSC, WB, CCM, gamma, `DBPC40`, `ABF2`, `BG`/`BHIST`/`BAF41` stats, `dw9807` AF)
- [x] GNSS RF and baseband (`mpss`, `qmi-gnss-bridge`, GeoClue, 11 SVs tracked outdoors at 34-41 dB-Hz)
- [x] `s2idle` and SoC `vmin` (`99.994%` residency over 10h 38m suspend, ~0.28%/h on 7300 mAh)
- [ ] Outdoor 3D GPS coordinate fix (only a 90 s porch run completed so far)
- [ ] Wall-charger (>500 mA USB-PD 9V) test
- [ ] 3.5 mm headset microphone test
- [ ] Bluetooth A2DP audio playback test
- [x] Clean `pmbootstrap install --zap` image rebuild on current overlay

## Fixed Issues

### Kernel (`UDPSendToFailed/linux`)
- `gcc-msm8953.c`: switch `csi{0,1,2}phytimer_clk_src` `SRC_SEL` from `2` to `4` (fixes rear camera `VFE sof timeout`).
- `panel-himax-hx8279`: clear and restore `MIPI_DSI_MODE_LPM` around page-4 `0xb8` writes and reset `last_page` on probe/power-off (fixes `dsi_err_worker: status=5`).
- `tfa9896` and sound card: wire 4x `TFA9896` with `TDMSI1IO`/`TDMSI2IO` enabled.
- `rt5665` and `apq8016_sbc`: check `regmap_read()` return value with bounded retry, derive 24.576 MHz `sysclk` from `PLL1`, wire `QUINARY_MI2S_RX/TX` and `jd-src = 1`.
- `s2mu004-fuelgauge`: scale `RSOC` as `0x4000 = 100%` and expose `status`.
- `s2mu004-muic-usb`: enable `CHG_MODE`, register `s2mu004-charger`, expose `otg-vbus`, clear `CTRL1_MANUAL_SW` for OTG host attach, map `BAT_STATUS 0x1` to `Standard`.
- `s2mm005`: forward Type-C Rp current limit (`500`/`1500`/`2000 mA`) unconditionally on attach/update, drive `usb_role_switch` and `vbus-supply`.
- `u_ether.c`: hold `dev->lock` across `port_usb`, queue, and `usb_ep_queue()` to stop `dwc3_gadget_ep_queue` warnings on OTG-to-gadget transitions.
- `wcn36xx`: ignore `WCN36XX_HAL_LOST_LINK_PARAMETERS_IND` (`312`), add `AES-128-CMAC` `IGTK` and `802.11w` PMF support.
- `qcom_wcnss.c`: wait for `handover_irq` and sleep `50 ms` before releasing proxy votes (fixes boot watchdog crashes at `+0.382 s`).
- `af_qrtr.c`: send `HELLO` synchronously before non-`HELLO` packets in `qrtr_node_enqueue()` (fixes intermittent `mpss` `dog.c:1535` 40 s boot stall).
- `ipa2-lite`, `lpass_codec`, MPM/DTS: gate IPA clock on suspend, disable unused `lpass_codec`, add 53-entry MPM wakeirq map, enable `system-pc` (`s2idle` only), switch GCC `xo` to `RPM_SMD_XO_A_CLK_SRC`.
- `leds-ktd2692.c` and DTS: request `ctrl-gpios` as `GPIOD_OUT_LOW` and add `output-low` to `flash_default`.
- `msm_gpu_devfreq.c`: tighten `simple_ondemand` defaults (`polling_ms=16`, `upthreshold=25`, `downdifferential=10`).
- `venus`: add `msm8953_freq_table` with `cx` OPP scaling (`114.29..465 MHz`), honor firmware `HFI_BUFFER_INPUT` size, force inline sequence headers on fw `<= 4.4.68`, enable `DISABLE_RC_TIMESTAMP` in CFR modes, set `vbuf->field = V4L2_FIELD_NONE`.
- `venus`: keep `WRAPPER_VDEC/VENC_VCODEC_POWER_CONTROL` at `0` in `vcodec_control_v3()` (fixes VPP encoder hangs).
- `venus`: throttle in-flight `HFI_BUFFER_INPUT` submissions to `num_input_bufs` (fixes `CREATE_BUFS` `Err_Fatal` at `venus_venc_host_driver.c:7554`).
- `venus`: align `+128` input headroom to `SZ_4K` in both `venc_try_fmt_common()` and `venc_queue_setup()` (fixes `640x480` GStreamer `-4`).
- `venus`: raise `BITRATE_DEFAULT` from `1 Mbps` to `8 Mbps` so unconfigured VBR callers encode usable `1080p`.
- `camss`: add VFE40 `PIX` Bayer ISP (`camss-vfe-40-isp.c`), `params`/`stats` metadata nodes (`camss-vfe-40-meta.c`), `13x10` `mesh_rolloff40`, `BAF41` with `CGC_OVERRIDE_1` `BIT(10)`, `DBPC40`, `ABF2`, `VIDIOC_EXPBUF`, `link_validate`, and `VFE_OUTPUT_CONTINUOUS` `drop_update_pending` / `~0u` mask (fixes 1 s rear camera stalls).

### Mesa (`UDPSendToFailed/mesa`)
- `fd5_emit.c` and `fd5_gmem.c`: use per-level `fd_resource_tile_mode()`.
- `fd5_emit.c` and `fd5_blitter.c`: program `highest_bank_bit` (`14` on `a506`) in `RB_MODE_CNTL` and `TPL1_MODE_CNTL`.
- `fd5_gmem.c`, `fd5_screen.c`, and `autotune`: wire `fd_autotune` and prefer `sysmem` for `a5xx` UBWC color passes (`+20.6%` median FPS in Plasma Mobile homescreen bench).
- `fd5` UBWC 1.0: add single-level 32bpp RGB and `1010102` UNORM, canonical `WZYX` tiled format order, and `RB_RENDER_CNTL` reset after binning pass before `tile[0]`.
- `freedreno_gmem.c`: stop double-multiplying `zsbuf_cpp` by `pfb->samples` (fixes `angelfish` `calc_nbins()` infinite loop).

### Userspace Packaging (`pmaports` overlay)
- `temp/ffmpeg`: export `AV_PIX_FMT_DRM_PRIME`, fall back to `{1, USEC_PER_SEC}` timebase when unset, copy `frame->height` rows in `v4l2_buffer_swframe_to_buf()` (fixes `SIGSEGV` on unaligned encoder heights).
- `temp/libcamera`: add `qcom-vfe40` pipeline/IPA with Chromatix `0x0309` YAML tuning, `SensorTimestamp` metadata, `ExposureTime` in microseconds, `stopDevice()` request cancellation, and `1280x960` default viewfinder.
- `device/community/soc-qcom-msm8953`: UCM2 profiles, `GSK_RENDERER=gl`, Firefox Venus preferences (`force-enabled`, disable AV1 and MSE VP9 so system `libavcodec` handles H.264), `mpv` `hwdec=v4l2m2m`, TuneD `ondemand`/`up_threshold=25`/`gpu_poll=16`/`vm.swappiness=180`, opt-in `qmi-gnss-bridge`.
- `device/community/device-qcom-msm8953`: USB runtime PM udev rule, `ExecCondition` skip for `msm-modem-uim-selection` and `ModemManager` on `SDA450`.
- `temp/plasma-mobile` and `main/postmarketos-ui-plasma-mobile`: fix `XDG_VTNR=1`, skip X11 proxy units when `DISPLAY` is unset.

## Known Quirks and Limitations

### Camera and Media Applications
- `plasma-camera` hardcodes `qputenv("QT_MEDIA_BACKEND", "ffmpeg")` and ignores `QT_MEDIA_BACKEND=gstreamer`.
- `qt6-qtmultimedia-ffmpeg` skips `h264_v4l2m2m` encoder (`AV_CODEC_CAP_HARDWARE` with empty `hw_cfgs`) and decoder (`AV_HWDEVICE_TYPE_NONE` with `METHOD_INTERNAL`), and `drm` hw context creation fails with `Bad address`. Video recording falls back to CPU `libx264` `yuv444p` at ~`10 fps`.
- `qt6-qtmultimedia-gstreamer` does not list `v4l2h264enc`.
- GNOME `snapshot` uses `pipewiresrc` and `v4l2h264enc` when `org.gnome.Snapshot enable-hardware-encoding` is set to `true` via `gsettings`. Upstream `aperture` drops `1080p` recording to ~`18 fps` with ~`0.5 s` hitches (only lists `I420`/`BGRx`/`RGBx`/`xBGR`/`xRGB` in `pipeline_tee`, forcing CPU `videoconvert` plus continuous `rqrr` QR scanning) and ignores `api.libcamera.rotation` (sideways portrait preview, no MP4 rotation matrix or EXIF tag). Direct `pipewiresrc ! v4l2h264enc` records `1080p` at `30.2 fps`.
- `cosmic-ext-camera` in Alpine is built without the `wgpu` GL backend and requires Vulkan, which `a506` lacks (`upload_ms=2493` CPU fallback).
- `qt6-qtwebengine` (`angelfish`) and Alpine `chromium` are built without `use_v4l2_codec`. Firefox is the working Venus browser path.
- `hevc_v4l2m2m` decoder reports error flags on some `x265` streams (self-encoded HEVC decodes cleanly). Excluded from `mpv.conf` along with `vp8_v4l2m2m`.

### Hardware, Kernel, and Platform
- `venc.c`: `STREAMOFF` followed by `STREAMON` on the same encoder fd without `REQBUFS(0)` returns `EINVAL` on the next `OUTPUT_MPLANE` `QBUF` after frames were processed (with or without `CREATE_BUFS`).
- `venus` `BITRATE_DEFAULT = 8000000`: unconfigured low-resolution streams use more bitrate (e.g. `640x480` synthetic `smpte` hit `5.57 Mbps`). Callers setting `V4L2_CID_MPEG_VIDEO_BITRATE` override it.
- `venus` `msm8953_res` still carries `sdm660` values for `cp_size`, `cp_nonpixel_size`, and `dma_mask` (unrelated to the fixed VPP hang).
- `wcn36xx`: occasional transient `hal_enter_bmps err=1` after association or roaming (does not persist).
- `remoteproc0` (`mpss`): rare `PBL boot timed out` (`-110`) during rapid `1 s` stop/start cycling. `ipa` pipe reset times out (~`8 s`) on `remoteproc0` stop.
- `irq-qcom-mpm` does not program `vMPM` wake timers (`TIMER0`/`TIMER1`), so `system-pc` is restricted to `s2idle` (`min-residency-us = <10000000>`).
- Waking with `KEY_POWER` from manual `/sys/power/state` while screen was on passes the press to PowerDevil (toggles screen off once).
- `qbootctl.service` fails (expected on non-A/B Samsung bootloader).
- `app-vvmd@autostart.service` fails in user systemd (phone voicemail daemon on Wi-Fi tablet).
- `qmi-gnss-bridge.service` installs disabled by default preset and needs `sudo systemctl enable --now qmi-gnss-bridge.service` after first boot.
- `pca953x 12-0020` (`PCAL6416A`) returns `-ENXIO` (unpopulated on rev 5, kept in shared DTS for older revisions).
- `bq25890-charger-0` (`11-006b` sub-charger) reports `temp=850` (no NTC wired to TS pin, matches Android 4.9.337).
- `cpu0: Failed to set OPP config` on boot from `qcom-cpufreq-nvmem` (`cpufreq-dt` still applies the full `652.8..1804.8 MHz` table).
- `camss-vfe-gen1.c`: concurrent RDI + PIX UB offset calculation assumes uniform `ub_size` across active WMs (safe for PIX-only).
- Do not blind-sweep `/dev/mem` across `0x01d00000..0x01dff000` while Venus is in `error` state (trips bus stall / TrustZone hard reset).
- Do not drop `snps,dis_u2_susphy_quirk`, `snps,dis_enblslpm_quirk`, or `snps,usb2-gadget-lpm-disable` (required for gadget enumeration).
- Do not alter DT sensor `rotation` (`270` rear / `90` front) to compensate for apps that ignore `api.libcamera.rotation`.

## Updating the Overlay

After modifying any of the 9 packages in a local `pmaports` checkout:

```sh
./sync-from-pmaports.sh /path/to/pmaports
git diff
```
