# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Headless-by-default boot: internal panel blanked from the initramfs, `multi-user.target` default, and the `o1s-headless-display` watcher that starts GNOME (autologin, external display only via generated `/etc/xdg/monitors.xml`) when a USB-C DP monitor is attached.
- Documentation of all upstream `t2s-mainline-linux` implementations (`docs/UPSTREAM.md`): fork point, per-subsystem design and caveats, post-fork delta refreshed through upstream HEAD `9fa628b` (2026-12-17) including AP-direct audio, synchronous DVFS/`schedutil`, GPU devfreq, working NFC, and reverted camera work, binary payload provenance, and the phased `o1s` porting plan.
- Initial Samsung Galaxy S21 (`SM-G991B`, `o1s`) mainline Linux `7.3-rc5` port derived from `t2s-mainline-linux`.
- Device tree `kernel/dts/exynos2100-o1s.dts` adapted from live `SM-G991B` hardware dumps.
- Native Arch Linux host build script `tools/build.sh` and `rootfs/initramfs.list.in`.
- Native `ext4` `/dev/sda34` root support alongside `rootfs.img` and `tmpfs` USB push fallback in `rootfs/rootfs.sh.in`.
- Project documentation (`AGENTS.md`, `docs/INDEX.md`, `docs/ARCHITECTURE.md`, `docs/STATUS.md`) and bilingual README pair (`README.md`, `README.pt-BR.md`).
- S2MPS23 LDO27 (`tsp_io`, 1.8V) and S2MPS24 LDO21 (`tsp_avdd`, 3.0V) ACPM regulator support for `o1s` touchscreen power.

### Fixed
- Fixed busybox `nc` EOF handling (`</dev/null`) and `usr/lib/os-release` symlink check in `rootfs/rootfs.sh.in`.
- Added stock Exynos 2100 DWC3 quirks (`snps,quirk-frame-length-adjustment = <0x20>`) to `kernel/dts/exynos2100-o1s.dts` for USB 2.0 hub stability.
