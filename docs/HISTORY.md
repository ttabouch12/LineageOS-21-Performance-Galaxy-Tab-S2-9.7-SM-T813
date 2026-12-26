> This is the README as it was before v2.0 (v1.0, v0.10-, v0.11- and v0.13-legacy). For the current ROM see the [main README](../README.md).

# LineageOS 21 Performance — Samsung Galaxy Tab S2 9.7 (SM-T813, gts210vewifi)

[![Support me on Ko-fi](https://img.shields.io/badge/Support%20me-Ko--fi-FF5E5B?logo=ko-fi&logoColor=white&style=for-the-badge)](https://ko-fi.com/ttabouch12)

An Android 14 performance build for the 2016 **Galaxy Tab S2 9.7 Wi-Fi (SM-T813)**:
a rebuilt LineageOS 21 with the ART JIT working for the first time on this device, a patched 3.10 kernel,
and a Magisk module that learns which apps you use and keeps them fast.

**Device:** SM-T813 · `gts210vewifi` · Snapdragon 652 (MSM8976: 4× Cortex-A72 + 4× Cortex-A53) · Adreno 510 · 3 GB RAM · eMMC
**ROM:** LineageOS 21 (Android 14) unofficial, built from [@retiredtab](https://github.com/retiredtab)'s device trees + the changes in `rom/`
**Kernel:** Linux 3.10.108 from [@syphyr](https://github.com/syphyr)'s `android_kernel_samsung_msm8976` + the patches in `kernel/patches/`

> **⚠️ Current recommendation: the legacy setup (v0.11-legacy).** The rebuilt ROM in v1.0 has a video-decoder issue found in
> daily use. Until that is fixed, the recommended install is retiredtab's original LineageOS 21 build + kernel b15 +
> Magisk module v11 — see [v0.11-legacy](#v011-legacy-lighter-system--second-screen-mode) and [Legacy setup](#legacy-setup-v010-legacy) below.

## What improved (vs. the untouched unofficial LineageOS 21)

- **ART JIT works.** On the stock build every app process ran with *zero* JIT code: anything not precompiled ran in the
  interpreter forever, and app profiles were never saved, so profile-guided compilation never happened. Now JIT, JIT
  profiles and app images all work.
- **App launch:** TikTok goes from multi-second UI loads to ~2 s to first window (≈1.98 s best cold start); apps you
  use most stay warm in memory and reopen in **0.2–0.3 s**.
- **Scrolling:** TikTok scroll jank roughly halved; YouTube and Chrome scroll with almost no dropped frames.
- **No more long throttling stalls:** the CPU now returns to full clock ~30 s after a heat spike instead of sitting at
  1.19 GHz for minutes.
- **Every app compiled:** all apps (incl. launcher, Settings, SystemUI, keyboard, WebView) are compiled ahead of time;
  big apps get profile-guided compilation + app image from a full screen walk; new installs/updates are compiled within
  a minute; a per-app A/B tuner keeps whichever filter launches faster.
- **Lighter system:** full Google Play services/Play Store replaced by microG, 23 unused system apps disabled.

## Key technical findings

1. **JIT, part 1 — memfd.** Android 14's JIT code cache needs `memfd_create(2)` with sealing (`F_SEAL_FUTURE_WRITE`);
   kernel 3.10 has neither. `kernel/patches/10-memfd.sh` backports the syscall + sealing to shmem (tested with
   `rom/memfdtest.c`, 11/11 checks), and the ROM lowers ART/Perfetto's "kernel ≥ 3.17" gate.
2. **JIT, part 2 — the zygote gate.** Even with memfd, `zygote64` logged *"Failed to create JIT Code Cache: Zygote memory
   only works with dual mappings"*: ART's `CacheOperationsMaySegFault()` refuses the dual-view JIT on arm64 kernels
   < 3.12. This 3.10 kernel already carries the fix ART guards against (`db6f41063`, `ESR_EL1_CM` in
   `arch/arm64/mm/fault.c`), so the gate is lowered to 3.10 (`rom/memfdver.sh`). Without it every 64-bit app runs "non JIT".
3. **Android 14 app images need profile-guided filters.** `speed` gives no `.art` app image; `speed-profile` with a rich
   profile does — for TikTok: 76 MB odex + 12 MB app image instead of a 1 GB odex, faster cold start, far fewer page faults.
4. **Thermal stalls.** The built-in thermal-engine rules trip at 90 °C but only release at **55 °C**, capping the A72 cluster
   at 1.19 GHz for minutes. `magisk/t813tune/te.conf` keeps the same trip points and releases at 80 °C.
5. **Launch delay is mostly app-process startup + storage.** Hot start (app still in RAM) is 0.2 s vs. 2–4.5 s cold, so
   keeping the user's most-used apps resident is the biggest win on 3 GB.
6. Build fixes for A14 on this tree: Wi-Fi HAL Soong wiring (`rom/wififix.sh`), non-normalized RFS symlink paths that break
   `system.img` packaging (`rom/rfsfix.sh`), and an OTA packaging hang when building as root with debugfs mounted (`rom/dbgfix.sh`).

## v0.13-legacy: less background load, cooler at rest

Module **v13-legacy** (`magisk/t813tune-v13-legacy/`) = v11 + fixes found with Perfetto and on-device A/B tests.
Same base: retiredtab's LineageOS 21 + kernel b15.

| Measured on the tablet | v11 | v13-legacy |
|---|---|---|
| system_server CPU, idle, screen on | 3970 ms/min | ~1220 ms/min (-69%) |
| Big-core temperature at rest | 56-58 Â°C | 48 Â°C |
| Notification shade jank (8 open/close) | 8.4-9.6% | 8.2-9.1% |
| App drawer scroll jank / median frame | 2.8% / 13 ms | 2.7% / 9 ms |
| Recents jank | 8.8% | 7.7% |

- **aotd:** v10n called `dumpsys power` once per package on every loop (17 calls = 2.4 s of system_server CPU, each
  holding the PowerManagerService lock that every touch also takes). Screen state now comes from boostd's `/dev/t813_screen`.
- **Thermal:** v12e's thermal-engine config ported (same 90 Â°C trips as the stock config dumped with `thermal-engine -o`,
  release at 80 Â°C instead of 55 Â°C); the `debug` line is dropped.
- **sched_boost:** reference-counted on this 3.10 HMP kernel (each `1` adds a reference; tune.sh ran twice, so it never
  returned to 0). A permanent boost put every thread on the A72s: in a 60 s scroll test 2.8% vs 3.3% jank but 5-8 Â°C hotter
  and 3x the big-core CPU time. Now 0 at rest; the kernel input boost (`sched_boost_on_input`, verified with an inert
  touchscreen event), boostd's launch boost and streamd's stream mode each hold one reference while active.
- **Polling loops** in streamd/netd use the shell's `read` instead of forking `cat` every second.
- **Not fixable with tuning:** shade/Recents jank comes from the legacy HWC1 composer (`present` ~7 ms per frame, SurfaceFlinger
  marks most frames "Display HAL"); SystemUI waits on buffers. CPU/GPU/DDR at max or 75% resolution only moved it 9.5% -> 7-8.7%.
  Android 14 has no `debug.sf.disable_backpressure` or HWUI render-ahead property to work around it.

Install: Magisk â†’ Modules â†’ `t813tune-v13-legacy.zip` (replaces v11, same id) â†’ reboot.
## v0.11-legacy: lighter system + second-screen mode

Same base as v0.10-legacy (retiredtab's LineageOS 21 + kernel b15), with module **v11** and a few extras. I use this
tablet mostly as a second screen for my PC (Apollo → Artemis), so this round was about a sharp, fast stream, faster
Wi-Fi and getting RAM back.

### Wi-Fi: 46 → ~74 Mbps download
- The radio link was never the problem: 5 GHz, 80 MHz, 2×2, MCS9 = **866 Mbps** link, signal around −30 dBm.
- Real TCP throughput was capped at ~38–46 Mbps down / ~35 up. Tracing every SDIO command showed the bus busy only
  ~37% of the time; most of the gap is the host **waiting for the Wi-Fi chip** (median ~1.8 ms per interrupt).
  Changing the SDIO clock (25/50/100 MHz), maxing the CPUs or pinning IRQs made no difference.
- UDP (no ACKs) reaches ~77 Mbps, which is the chip/firmware ceiling. TCP lost ~40% to per-packet ACKs.
- Fix: `netd.sh` switches on TCP delayed-ACK (`tcp_delack_seg=16`, Qualcomm kernel knob) only while a download is
  heavy (>800 rx packets/s) and back to stock when idle, so page loads aren't slowed. Result: **72–74 Mbps** down.
- Tried and dropped: extra `WCNSS_qcom_cfg.ini` options (bus-bandwidth thresholds, TCP ACK aggregation, TX packet
  bundling). They either did nothing or made the router kick the tablet every 15–30 s. The ini is left stock.

### Lite display tile + automatic stream mode
- `apps/litetile`: a tiny Quick Settings tile (**Lite display**). On = UI rendered at 75% (1152×1536 @ 240 dpi) and
  upscaled by the display hardware (fewer pixels for the GPU, less graphics memory). Off = native 1536×2048.
- `streamd.sh`: when Artemis/Moonlight comes to the front it always switches to **native resolution** (Apollo matches the
  client resolution, so the stream stays sharp), pauses the AOT compile daemon and any running dex2oat, and trims cached
  apps (at most once a minute). Leaving the app restores everything, including lite mode if the tile is on.

### Lighter system
- `tools/debloat.sh`: disables 34 system apps a Wi-Fi-only second screen doesn't need (ad services, federated compute,
  Health Connect, printing, NFC, screensavers, webcam mode, updater, …). `sh debloat.sh restore` re-enables them.
- On my unit I also swapped YouTube for **Tubular** (NewPipe fork) and kept a single launcher (Launcher3 instead of
  Lawnchair + Launcher3): YouTube alone was ~765 MB with its JS sandbox, Lawnchair ~180 MB on top of Launcher3.
- KTweak subset (only the nodes that exist on 3.10): `sched_child_runs_first=1`, `perf_cpu_time_max_percent=5`,
  `vm.stat_interval=10`, `dirty_writeback_centisecs=3000`.
- After a fresh boot: ~1.13 GB used / 1.73 GB free, compressed swap empty.

### Tested and rejected
| Idea | Result on this tablet |
|---|---|
| Android Go mode (`ro.config.low_ram`) | Makes SystemUI fall back to software rendering on a 2048×1536 panel. Skipped |
| Vulkan UI (`debug.hwui.renderer=skiavk`) | Apps don't render with the old Adreno 510 Vulkan driver |
| BFQ I/O scheduler | ~100 ms slower cold starts than deadline under background I/O |
| Wi-Fi low-latency mode | No measurable change in ping (7–10 ms median either way) |
| KSM, cached-apps freezer | Not available on this 3.10 kernel |
| SurfaceFlinger latch-unsignaled | Already enabled in the ROM |

UI scrolling in Settings measured 0% janky frames, 90th percentile 13 ms.

### Install (on top of v0.10-legacy)
1. Magisk → Modules → install `t813tune-v11.zip` (replaces v10), reboot.
2. Install `litetile.apk`, then edit Quick Settings and add **Lite display**.
3. Optional: `adb push tools/debloat.sh /data/local/tmp/ && adb shell su -c sh /data/local/tmp/debloat.sh`
## Legacy setup (v0.10-legacy)

The configuration used before the ROM rebuild, and currently the recommended one:

1. TWRP → Wipe System, Data, Cache, Dalvik.
2. Install retiredtab's **`lineage-21.0-20261005-UNOFFICIAL-gts210vewifi.zip`** (from his SourceForge / XDA thread; not redistributed here).
3. Install Image → **`boot_legacy_b15_magisk.img`** → Boot (kernel b15: memfd backport, OC A53 1.57 / A72 1.96 / GPU 720 MHz, Magisk pre-patched).
4. Boot, install the Magisk app, then module **`t813tune-v10.zip`** (source in `magisk/t813tune-v10/`) and reboot.

Module v10: memory daemon (frees RAM when TikTok/YouTube/Chrome come to front), AOT `speed` daemon, ART heap tuning,
USAP pool, lmkd thresholds, CPU/GPU floors with launch + touch boost, zram 2 GB, Wi-Fi/TCP tuning, Galaxy S23 identity for TikTok.
On this ROM ART's JIT stays off (its memfd gate needs kernel ≥ 3.17); everything relies on ahead-of-time compilation.

## Install (v1.0 rebuilt ROM)

You need TWRP. **Back up first** (TWRP backup of System + Boot, and your APKs: `tools/flash/apkbackup.ps1`).

1. TWRP → Wipe → Advanced: System, Data, Cache, Dalvik (first install; a clean flash is required coming from another build because the signing keys differ).
2. Install `lineage-21.0-20261129-UNOFFICIAL-gts210vewifi.zip`.
3. Install Image → `boot_newrom_b15.img` → Boot (patched kernel: memfd/JIT, OC A53 1.57 GHz / A72 1.96 GHz / GPU 720 MHz).
4. Install `Magisk.zip` (Magisk APK renamed).
5. Boot, open Magisk once, install the module `t813tune-v12.zip`, reboot.

Files are on the [Releases](../../../releases) page. Updates later can be dirty-flashed (zip → boot image → Magisk).

## Repository layout

| Path | Contents |
|---|---|
| `kernel/patches/` | Kernel patch scripts (applied by `kernel/scripts/build6.sh`) |
| `kernel/dt-overclock/` | Device-tree override (CPU/GPU OPP + voltage tables) |
| `kernel/scripts/` | Docker build image, kernel build + boot image packing (`mk6.sh` = kernel + ROM ramdisk) |
| `rom/` | LineageOS 21 build recipe and patch scripts (`ob.sh` → opt, Wi-Fi, ART gates, RFS, debugfs, build) |
| `magisk/t813tune/` | Magisk module v12e (source) |
| `magisk/t813tune-v10/` | Magisk module v10 (legacy setup) |
| `magisk/t813tune-v13-legacy/` | Magisk module v13-legacy (legacy setup: v11 + aotd fix, 80 Â°C thermal release, sched_boost at rest 0) |
| `magisk/t813tune-v11/` | Magisk module v11 (legacy setup: Wi-Fi delayed-ACK, stream mode, Lite display, KTweak subset) |
| `apps/litetile/` | Lite display Quick Settings tile (Java, built with plain SDK tools: `build.ps1`) |
| `tools/debloat.sh` | Disable/restore unused system apps |
| `tools/bench/` | Measurement scripts: real-tap launch → first video frame, hot start, comments sheet, scroll jank |
| `tools/flash/` | TWRP flash / dirty-flash / APK backup & restore helpers (Windows PowerShell + adb) |

Scripts were written for one build machine (Windows + WSL2 + Docker); paths inside them may need adjusting.

### Magisk module t813tune v12e

- **memd:** learns which apps you open, keeps the top 5 (last 14 days) resident, trims other cached apps when RAM is low,
  raises audio/video/decoder thread priority of the foreground app.
- **aotd:** keeps every app compiled (`speed`; big apps `speed-profile` + app image, recompiled when the profile grows),
  compiles new installs within 60 s, honours per-app winners from **abtune** (cold-start A/B of both filters).
- **boostd:** all CPU/GPU/DDR to max for 4 s on every app launch, mild floors while the screen is on, preloads the top
  apps' code into page cache on screen-on.
- **thermald + te.conf:** thermal-engine with 80 °C release; **tune.sh:** HMP scheduler placement, zram, I/O, network, input boost.
- **exer.sh:** walks an app's screens so its profile covers (almost) every path; **lowres.sh:** optional 1536×1152 render mode.

### Compiler filter A/B (cold start, `am start -W`, avg of 3, measured on-device by `abtune.sh`)

| App | `speed` | `speed-profile` + app image | Kept |
|---|---|---|---|
| TikTok | 2419 ms | **1749 ms** (−28 %) | speed-profile |
| YouTube (Morphe) | 2165 ms | **1502 ms** (−31 %) | speed-profile |
| YouTube Music | 1916 ms | **1730 ms** | speed-profile |
| Aurora Store | 960 ms | **814 ms** | speed-profile |
| Chrome | 783 ms | 764 ms | speed-profile |
| Magisk / Orion / Ampere | ≈ equal | ≈ equal | speed |

Big apps launch ~30 % faster profile-guided (app image + far smaller odex on slow eMMC); small apps don't care.

## Known limitations

- **Camera does not work** (disabled in the device tree: legacy HAL1 camera blobs; Android 11+ removed HAL1 support).
- `screencap` fails (`gralloc-mapper is missing`) — old graphics mapper HAL; does not affect performance.
- TikTok's own UI thread is the remaining limit when opening heavy sheets (comments); the A72 cluster reaches 90 °C after
  ~40 s of continuous scrolling.

## Credits

- [@retiredtab](https://github.com/retiredtab) — LineageOS 18.1–21 for the Tab S2 family: device trees, manifests, monthly patches
  ([LineageOS-build-manifests](https://github.com/retiredtab/LineageOS-build-manifests), [gts210vewifi](https://github.com/retiredtab/gts210vewifi),
  [msm8976-common](https://github.com/retiredtab/msm8976-common), [proprietary_vendor_samsung_msm8976](https://github.com/retiredtab/proprietary_vendor_samsung_msm8976))
- [@syphyr](https://github.com/syphyr) (Deltadroid) — [android_kernel_samsung_msm8976](https://github.com/syphyr/android_kernel_samsung_msm8976)
- [@lpedia](https://github.com/lpedia) — Tab S2 LineageOS builds and testing
- [@LineageOS](https://github.com/LineageOS) and the LineageOS-UL (unofficial legacy) project — ROM base
- [@topjohnwu](https://github.com/topjohnwu) — [Magisk](https://github.com/topjohnwu/Magisk)
- [@dvdhrm](https://github.com/dvdhrm) (David Rheinsberg/Herrmann) — memfd and file sealing (Linux 3.17)
- [@joelagnel](https://github.com/joelagnel) (Joel Fernandes) — `F_SEAL_FUTURE_WRITE` (Linux 5.1)
- [@minlexx](https://github.com/minlexx) (Alexey Minnekhanov) — postmarketOS memfd backport for an older Samsung kernel, used as reference
- [@k-laus](https://github.com/k-laus) — original postmarketOS port of this tablet
- [@TeamWin](https://github.com/TeamWin) — TWRP · [@LawnchairLauncher](https://github.com/LawnchairLauncher) — Lawnchair
- [microG](https://microg.org), Perfetto/trace_processor, the msm8956-mainline community
- Sultan Alsawaf (kerneltoast) — the "boost on zygote fork" idea; Google's iorap/app-image work and the Paralfetch (FAST'23) paper for the I/O analysis
- Built with help from Claude (Anthropic) and a local LLM (llama.cpp)

## Disclaimer

Overclocking, custom kernels and thermal changes can damage hardware or data. The thermal trip points are unchanged from the
stock configuration, but you use this at your own risk. Keep a TWRP backup and the stock boot image.

## ☕ Support

This project is free and always will be. If it saved you time, or gave an old device a second life,
you can buy me a coffee. It's completely optional: stars, bug reports and pull requests help just as much.

<a href="https://ko-fi.com/ttabouch12"><img src="https://ko-fi.com/img/githubbutton_sm.svg" alt="Support me on Ko-fi" height="36"></a>
