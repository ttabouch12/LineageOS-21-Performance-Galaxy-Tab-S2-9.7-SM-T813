# v2.0 ROM patches

One patch per project. File name = project path with `/` as `_` (for example `frameworks_native.patch` goes in `frameworks/native`). Apply with `git apply`.
Base: LineageOS 21 with retiredtab's `msm8976` manifest and monthly patches, December 2026 security level.

Not included, because they are binaries: the V@269 GPU driver package (`T813GfxDriver.apk`, see `../tools/mkdrv.sh`) and Samsung's camera and fingerprint libraries (from your own firmware or retiredtab's vendor tree; `../camera` prepares the camera ones).
