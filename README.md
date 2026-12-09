<h1 align="center">o1s-mainline</h1>

<p align="center">
  Mainline Linux (7.3-rc5) port for the Samsung Galaxy S21 (SM-G991B, Exynos 2100, codename <code>o1s</code>), running Arch Linux ARM and GNOME natively on UFS storage.
</p>

<p align="center">
  <a href="https://github.com/Leandro-74/o1s-mainline">English</a> | <a href="README.pt-BR.md">Português</a>
</p>

> ⚠️ Experimental hardware bring-up. Only ever flash the `boot` partition. Never write `sboot`, `pit`, `modem`, `efs`, `sec_efs`, or `cpefs`.

## About

This project brings bare-metal mainline Linux to the Samsung Galaxy S21 (`SM-G991B`, `o1s`) so the device can run as a portable Linux desktop or server. It is derived from [t2s-mainline-linux](https://github.com/jimmycarles9991-glitch/t2s-mainline-linux) for the Galaxy S21+ (`SM-G996B`) and adapts the device tree, power rails, and build tooling for `o1s`.

## Features

- Boot mainline Linux `7.3-rc5` natively via an AArch64 boot stub packed into the `boot` partition
- Run GPU-accelerated Wayland graphics on Mali-G78 using Panfrost and Mesa
- Use internal UFS 3.1 storage natively (`/dev/sda34`) without an Android layer
- Output video to external monitors over USB-C DisplayPort Alt Mode
- Connect over Wi-Fi (BCM4375B1 PCIe), Bluetooth (BCM4375B1 UART), USB-C OTG host, and USB Ethernet/SSH
- Monitor battery, USB-PD charging, thermal zones, backlight brightness (`s6e3fab-bl`), buttons, and rear LED torch

## Requirements

- Samsung Galaxy S21 (`SM-G991B`, Exynos 2100) with an unlocked bootloader
- Arch Linux `x86_64` build host with `aarch64-linux-gnu-gcc`, `clang`, `lld`, `dtc`, `bc`, `bison`, `flex`, `openssl`, `pahole`, `xz`, `python3`, `adb`, and `heimdall`
- A clean `boot.img` backup from your own device
- Proprietary Wi-Fi, Bluetooth, and touchscreen firmware extracted from your own device (see [`firmware/README.md`](firmware/README.md))

## Installation

```bash
git clone https://github.com/Leandro-74/o1s-mainline.git
cd o1s-mainline
git clone --depth 1 --revision e767a4ea70a3992c37ed604157d32f0dfbf9b1e3 https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git linux
```

Place a static `aarch64` `busybox` binary at `artifacts/busybox` and your device firmware blobs in `firmware/` as described in [`firmware/README.md`](firmware/README.md).

## Usage

Build the kernel `Image`, device tree (`exynos2100-o1s.dtb`), and flashable boot image:

```bash
STOCK=/path/to/boot-stock.img ./tools/build.sh
```

Flash only the `boot` partition in Download Mode:

```bash
sudo heimdall flash --BOOT artifacts/boot-o1s-mainline.img
```

### First run

1. Boot the device with USB connected to the host PC.
2. Configure the host USB Ethernet interface with `10.21.0.1/24` and NAT.
3. Stream `ArchLinuxARM-aarch64-latest.tar.gz` to `10.21.0.2:2324` for a safe `tmpfs` boot, or format `/dev/sda34` as `ext4` with an Arch Linux ARM rootfs for persistent native boot.
4. Connect via `ssh root@10.21.0.2`.

## Project structure

```text
o1s-mainline/
├── bootloader/       # AArch64 boot stub and Android boot image packer
├── docs/             # Project documentation (start at docs/INDEX.md)
├── firmware/         # Instructions for device-extracted firmware (no blobs shipped)
├── kernel/           # Exynos 2100 patches, config fragments, drivers, and o1s DTS
├── mesa/             # Panfrost Mali-G78 patch script
├── rootfs/           # Initramfs PID 1 and rootfs mount script
├── tools/            # Build and flash scripts
├── CHANGELOG.md
├── LICENSE
├── README.md
└── README.pt-BR.md
```

## How it works

Samsung S-Boot initializes DRAM and the `s6e3fab` AMOLED display, then loads the `boot` partition. The `bootloader/stub.bin` payload unmasks the DECON hardware trigger and hands execution to the mainline `aarch64` kernel with `exynos2100-o1s.dtb`. See [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) and [`docs/STATUS.md`](docs/STATUS.md) for hardware details and current bring-up state.

## Contributing

Found a bug or have an idea? Open an [issue](https://github.com/Leandro-74/o1s-mainline/issues) or send a pull request.

## License

This project is licensed under the GPL-2.0 license. See the [LICENSE](LICENSE) file for details.
