# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Initial Samsung Galaxy S21 (`SM-G991B`, `o1s`) mainline Linux `7.3-rc5` port derived from `t2s-mainline-linux`.
- Device tree `kernel/dts/exynos2100-o1s.dts` adapted from live `SM-G991B` hardware dumps.
- Native Arch Linux host build script `tools/build.sh` and `rootfs/initramfs.list.in`.
- Native `ext4` `/dev/sda34` root support alongside `rootfs.img` and `tmpfs` USB push fallback in `rootfs/rootfs.sh.in`.
- Project documentation (`AGENTS.md`, `docs/INDEX.md`, `docs/ARCHITECTURE.md`, `docs/STATUS.md`) and bilingual README pair (`README.md`, `README.pt-BR.md`).

### Fixed
- Fixed busybox `nc` EOF handling (`</dev/null`) and `usr/lib/os-release` symlink check in `rootfs/rootfs.sh.in`.
