# v2.0 kernel

- `patches/`: numbered scripts, run inside the kernel source in order (`build6.sh` does it). The same result as one commit: branch `t813-performance` of the kernel fork.
- `patches-tested-no-gain/`: Wi-Fi experiments that brought no measurable speed. Not in the release.
- `config-b25`: kernel config. `opt_b16.sh`: extra config switches. `b25.sh`: how the release kernel was built.
- `override.dtsi`: device-tree clocks and voltages. For the SM-T813 only: start from your own stock table on any other device.
- `21-msm8976_kernel-jan-2025.diff`: retiredtab's security patch, applied first.
