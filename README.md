# LineageOS 21 (Android 14) for Samsung Galaxy Tab S2 9.7 — SM-T813 / gts210vewifi

[![Support me on Ko-fi](https://img.shields.io/badge/Support%20me-Ko--fi-FF5E5B?logo=ko-fi&logoColor=white&style=for-the-badge)](https://ko-fi.com/ttabouch12)

A complete, tuned LineageOS 21 ROM for the 2016 **Galaxy Tab S2 9.7 Wi-Fi (SM-T813)**, with working cameras, fingerprint reader and fast Wi-Fi.
The kernel, fixes and tuning are all inside the ROM zip. Root is optional.

| | |
|---|---|
| **Device** | SM-T813 only, codename `gts210vewifi` |
| **Hardware** | Snapdragon 652 (MSM8976: 4× Cortex-A72 + 4× Cortex-A53), Adreno 510, 3 GB RAM |
| **Android** | 14 (LineageOS 21, unofficial), security patch December 2026 |
| **Kernel** | Linux 3.10.108, [source branch `t813-performance`](https://github.com/ttabouch12/android_kernel_samsung_msm8976/tree/t813-performance) |
| **Download** | [Releases](../../releases/latest) |

> **Do not flash this on the SM-T713, T719 or T819.** They are close relatives, but they need their own build. See [Using this for other devices](#using-this-for-other-devices).

## Screenshots

| Home | Settings | About | Camera |
|---|---|---|---|
| ![Home screen](docs/img/home.png) | ![Settings](docs/img/settings.png) | ![About tablet: SM-T813, Android 14](docs/img/about.png) | ![Camera app with a live preview](docs/img/camera.png) |

## What works

| Feature | Status | Notes |
|---|---|---|
| Fingerprint reader | ✅ | Enrolling and unlocking. Adding a finger can fail now and then: try again |
| Rear camera | ✅ | 8 MP photos (3264×2448), 1080p30 video with sound |
| Front camera | ✅ | 1.5 MP photos (1440×1080) |
| Wi-Fi | ✅ | 175–315 Mbps down / 170–285 up on a local network (it was 30 / 17 before the fixes) |
| Speakers | ✅ | With a speaker correction tuned from a measurement |
| Video decoding | ✅ | Hardware H.264, HEVC, VP8, VP9. AV1 in software |
| Touch, hardware keys, rotation, light sensor | ✅ | |
| Bluetooth | ✅ | Turns on. Audio codecs not tested |
| USB, charging, microSD | ✅ | |
| Screenshots | ✅ | Broken in v1.0, fixed |
| SELinux | ✅ | Enforcing |
| JIT and app profiles | ✅ | Needed a kernel backport, see below |

The cameras and the TikTok driver were tested on the build just before this one, with the same files. They were not re-tested on the final zip.

## What does not work or was not tested

| Feature | Status |
|---|---|
| Per-app data usage statistics | ❌ Needs eBPF, which kernel 3.10 does not have |
| Storage encryption | ❌ Not supported by this build. Anyone with the tablet and TWRP can read your files |
| Vulkan in apps | ❌ Apps fall back to OpenGL |
| More than 60 Hz | ❌ The panel sets its own refresh rate |
| GPS, Bluetooth audio, headphone jack, fast charging, Widevine level (HD Netflix) | ❔ Not tested on this build |
| Standby battery drain | ❔ Not measured |

Google apps are **not** included. Install microG or a GApps package for Android 14 (arm64) yourself if you need them.

## Install

**You need:** an SM-T813 with TWRP (tested with 3.7.0_9), a charged battery, and a backup. A first install erases the tablet.

1. Download the ROM zip from [Releases](../../releases/latest) and check it against `SHA256SUMS.txt`.
2. Copy it to a microSD card, or use `adb push` in TWRP.
3. Boot TWRP: tablet off, then hold **Home + Volume Up + Power**.
4. Make a TWRP backup of System, Boot and Data, and copy it off the tablet.
5. **Wipe → Format Data**, type `yes`. Then **Wipe → Advanced Wipe**: tick System, Cache and Dalvik.
6. **Install** the ROM zip.
7. *Optional, root:* download Magisk from [its official page](https://github.com/topjohnwu/Magisk/releases), rename the `.apk` to `.zip` and install it in TWRP.
8. *Optional:* install your GApps package now, before the first start.
9. **Reboot → System.** The first start takes a few minutes.
10. *Optional, needs root:* in Magisk → Modules, install `t813tune-v15.zip` and reboot.

To hide the on-screen buttons and use the hardware keys: Settings → System → Buttons → turn off **Enable taskbar**.

### Updating

- **From v1.0 or another ROM:** do a clean install, as above.
- **From v2.0 to a later version:** install the new zip over the old one. Your data stays. If you use root, install Magisk again right after the zip.
- ⚠️ **Going to a different ROM? First remove your fingerprints and set the screen lock to None.** This ROM checks your PIN with the tablet's secure hardware. Most other builds use a software check that can't read that PIN, so you would be locked out.

### If it doesn't start

Hold **Volume Down + Power** for about 10 seconds to restart it. Then start TWRP with the buttons above, and restore your backup or install the zip again.

## What is inside

### Measured results

| | Before | Now |
|---|---|---|
| Wi-Fi, local network | 30 down / 17 up Mbps | 175–315 / 170–285 |
| Start until the animation ends | 39.8 s | 32.4 s |
| TikTok, stuttering frames | 26–33 % | 18–20 % |
| CPU, 8 cores for 90 s | 310 jobs | 339 jobs |
| Android messaging (binder) load test | 2250 ms | 1950 ms |
| Chrome cold start | 0.80 s | 0.65 s |
| YouTube / YouTube Music cold start (with the module) | 3.4 / 2.0 s | 1.9 / 1.6 s |

Measured on one tablet. Yours will differ.

### In the ROM

- **Camera:** Samsung's Android 7 camera HAL on Android 14, through small shims. Taking a photo crashed because `android::Fence` grew from 8 to 12 bytes since Android 7; `camera/Fence.cpp` gives the HAL the old layout.
- **Fingerprint:** Samsung `libbauthserver` through the Lineage HIDL 2.3 service, with the hardware gatekeeper. The HAL crashes if `/data/biometrics/fp/User_0` is missing, so init creates it.
- **Video and screenshots:** the graphics allocator had the wrong SELinux label. That broke every software-decoded video, and screenshots.
- **Per-app GPU driver:** Adreno driver V@269 for TikTok only, through Android's own updatable-driver mechanism. The system keeps V@251, because V@269 leaves some Compose apps blank. Needed two fixes: a namespace fallback for devices without VNDK, and an Android 14 bug that aborts even when the driver loads.
- **Speaker correction** (`t813spk`): a small effect that cuts a measured 5–8 kHz peak, lifts the low mids and limits peaks. Built-in speakers only.
- **Faster start:** parallel SELinux relabelling in ueventd, and a boot animation that ends as soon as the system is ready.
- **ART:** JIT enabled on kernel 3.10, jemalloc with thread caches, system apps precompiled.

### In the kernel

- **Wi-Fi (QCA6174 over SDIO):** after a warm restart the chip stayed at 1.8 V, so the bus fell back from 200 MHz to 50 MHz. The kernel now power-cycles the chip.
- **`memfd_create` with seals**, which Android 14's JIT needs.
- **Undervolt** you can change while running, for CPU and GPU. Clocks: A53 1.57 GHz, A72 1.96 GHz, GPU 720 MHz.
- **Binder** with fine-grained locks, **LZ4** from Linux 5.4, zram same-element pages, zswap off.
- **Crash fix:** `adsprpc` used a mutex before creating it, so a restart of the audio processor took the whole kernel down.

### In the optional module (`t813tune-v15.zip`)

Turns on the undervolt, keeps your most-used apps in memory, compiles apps in the background, and boosts the clocks on touch and app launch. It also releases thermal limits at 80 °C instead of 55 °C, so the tablet recovers quickly after getting hot.

## Using this for other devices

The kernel branch and most fixes are not tied to this exact tablet. **None of the devices below were tested by me**; use the list as a starting point.

| Hardware | Devices | What you can reuse |
|---|---|---|
| Same tablet family | SM-T713 (8.0 Wi-Fi), SM-T719 (8.0 LTE), SM-T819 (9.7 LTE) | Nearly everything. Build with that model's own device tree. Speaker tuning must be measured again |
| Snapdragon 652 / 653 (MSM8976) and 650 (MSM8956) with a 3.10 kernel | For example Galaxy A9 / A9 Pro (2016), C9 Pro, Xiaomi Mi Max and Redmi Note 3 Pro, LG G5 SE, LeEco Le 2, Sony Xperia X | memfd, binder, LZ4, zram, `adsprpc` fix, undervolt parameters, Android 14 JIT changes |
| Adreno 510 | The same devices | Per-app driver loader with V@269. V@415 and V@502 list the 510 but crash on this 3.10 kernel |
| QCA6174 on SDIO | Boards using the `qcacld-2.0` driver | SDIO power-cycle patches, and `pmf=0` if 802.11w stops packet aggregation |
| Any device on kernel 3.10 | | `10-memfd.sh`, `24-adsprpc-ssr-mutex.sh`, `30-binder-finelock.sh`, `rom/memfdver.sh` |
| Samsung devices with old camera or `libbauthserver` blobs | | `Fence.cpp` shim, fingerprint folder fix, hardware gatekeeper setup |

**Read before reusing:** voltage and clock tables (`override.dtsi`, `uv_*` values) belong to this exact chip bin. Copying them to another device can make it unstable. Start from your own stock table.

### Build it yourself

1. Get LineageOS 21 with [retiredtab's manifests](https://github.com/retiredtab/LineageOS-build-manifests) for `gts210vewifi`.
2. Apply the patches in [`rom/v2/patches`](rom/v2/patches). The file name is the project path, with `/` written as `_`.
3. Camera blobs: run the scripts in [`rom/v2/camera`](rom/v2/camera), first `apply_camera_los21.sh`, then `apply_fix1.sh`.
4. The V@269 driver package is not in the source tree because it holds Qualcomm binaries. Build it with [`rom/v2/tools/mkdrv.sh`](rom/v2/tools/mkdrv.sh), or remove `T813GfxDriver` from `msm8976.mk`.
5. `breakfast gts210vewifi && m bacon`. A full build took about 1.5–2 hours on 22 threads, with 28 GB RAM for Linux.
6. Kernel: branch [`t813-performance`](https://github.com/ttabouch12/android_kernel_samsung_msm8976/tree/t813-performance), GCC 4.9, config `t813_perf_defconfig`. The same changes as small separate patches are in [`kernel/v2/patches`](kernel/v2/patches).

The scripts come from one build machine, so paths in them need adjusting.

## Repository layout

| Path | Contents |
|---|---|
| `rom/v2/` | v2.0 ROM patches, camera and driver scripts |
| `kernel/v2/` | v2.0 kernel patches, config, device-tree override, build scripts |
| `magisk/t813tune-v15/` | Optional module, source |
| `rom/`, `kernel/`, `magisk/` (other folders) | v1.0 and the legacy releases |
| `tools/`, `apps/` | Benchmarks, flashing helpers, Lite display tile |
| [`docs/HISTORY.md`](docs/HISTORY.md) | The old README: v1.0, legacy setups, older findings |

## Credits

- [@retiredtab](https://github.com/retiredtab): device trees, manifests and monthly patches for the Tab S2 family
- [@syphyr](https://github.com/syphyr) (Deltadroid): the kernel this is based on
- [@helenkwok](https://github.com/helenkwok): the Tab S2 camera port this one started from
- [@yassinely6](https://github.com/yassinely6): fingerprint and hardware gatekeeper setup for `msm8976-common`
- [@tomtombombadil](https://github.com/tomtombombadil): fingerprint notes for the SM-T713
- [@jmpfbmx](https://github.com/jmpfbmx): fine-grained binder for MSM8976
- [LineageOS](https://github.com/LineageOS), [@topjohnwu](https://github.com/topjohnwu) (Magisk), [TeamWin](https://github.com/TeamWin) (TWRP)
- Everyone credited in [`docs/HISTORY.md`](docs/HISTORY.md)

## Licence and disclaimer

Kernel code is GPL-2.0. Changes to Android projects keep the licence of each project. The ROM contains Samsung and Qualcomm binaries that belong to their owners.

This ROM overclocks the CPU and GPU. You use it at your own risk: keep a backup.

If it saved you time, you can buy me a coffee. Bug reports and pull requests help just as much.

<p>
  <a href="https://ko-fi.com/ttabouch12"><img src="https://ko-fi.com/img/githubbutton_sm.svg" alt="Support me on Ko-fi" height="36"></a>
  <a href="https://github.com/ttabouch12/simbridge/blob/main/docs/donate.md#binance"><img src="https://raw.githubusercontent.com/ttabouch12/simbridge/main/docs/images/donate/binance.svg" alt="Support me on Binance" height="36"></a>
  <a href="https://github.com/ttabouch12/simbridge/blob/main/docs/donate.md#monero"><img src="https://raw.githubusercontent.com/ttabouch12/simbridge/main/docs/images/donate/monero.svg" alt="Support me with Monero" height="36"></a>
</p>
