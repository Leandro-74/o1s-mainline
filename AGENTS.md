# AGENTS.md

Project-specific instructions for `o1s-mainline`.

## Stack
- Linux kernel (`7.3-rc5` mainline base, commit `e767a4ea70a3992c37ed604157d32f0dfbf9b1e3`), ARM64 (`aarch64`)
- Custom Exynos 2100 device tree (`kernel/dts/exynos2100-o1s.dts`), out-of-tree C drivers (`kernel/drivers/`), and kernel patches (`kernel/patches/`)
- AArch64 boot stub (`bootloader/stub.S`, `bootloader/stub.c`, `bootloader/pack.py`)
- Initramfs (`rootfs/init.c`, `rootfs/rootfs.sh.in`) targeting Arch Linux ARM + GNOME + Mesa Panfrost
- Shell and Python build/flash tooling (`tools/`)

## Target Systems
- **Build host:** Arch Linux (`x86_64`) with `aarch64-linux-gnu-gcc`, `clang`, `ld.lld`, `dtc`, `python3`, `heimdall`, `adb`
- **Target device:** Samsung Galaxy S21 (`SM-G991B`, codename `o1s`, Exynos 2100, `aarch64`)

## Issue Tracking
- Issue-tracked repository: **yes** (`Leandro-74/o1s-mainline`). Open a GitHub issue before any change, fix, or addition.

## Build and Verification Commands (Arch Linux Host)
- Build bootloader stub: `./bootloader/build.sh`
- Build kernel `Image`, `exynos2100-o1s.dtb`, and packed boot image: `./tools/build.sh`
- Syntax-check shell scripts: `bash -n tools/build.sh`
- Syntax-check Python scripts: `python3 -m py_compile bootloader/pack.py`

## Documentation
- Start at [`docs/INDEX.md`](docs/INDEX.md).

## Project-Specific Safety Rules
- Only ever flash the `boot` partition (`/dev/block/by-name/boot` or `heimdall flash --BOOT`). Never write `sboot`, `pit`, `modem`, `efs`, `sec_efs`, or `cpefs`.
- Never commit proprietary firmware blobs (`*.bin`, `*.hcd`, `*.blob`, `nvram*.txt`, `bcmdhd_*`), partition images (`*.img`), or device dumps (`reference/`).
- Keep the USB gadget network (`usb0`, `10.21.0.2/24`) and ACM serial console (`ttyGS0`) available as the recovery path.
