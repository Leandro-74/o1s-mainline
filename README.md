# Mainline Linux on the Samsung Galaxy S21 (Exynos 2100, "o1s")

Mainline Linux (`7.3-rc5` base) port for the **Samsung Galaxy S21 (SM-G991B, codename `o1s`, Exynos 2100)**, running Arch Linux ARM + GNOME natively on UFS storage.

Derived from and heavily based on the incredible [t2s-mainline-linux](https://github.com/jimmycarles9991-glitch/t2s-mainline-linux) project for the Galaxy S21+ (SM-G996B).

## Hardware differences vs `t2s` (S21+)

Verified from live SM-G991B device tree and `/proc/iomem` dumps:

| Component | Galaxy S21+ (`t2s`) | Galaxy S21 (`o1s`) |
| --- | --- | --- |
| Display DDIC | `s6e3fab` (`unbound2_a3_s0`, 6.7", 1080×2400) | `s6e3fab` (`unbound1_a3_s0`, 6.2", 1080×2400) |
| Touchscreen | `slsi,slsi_ts` @ `0x48` (`y792_t2.bin`) | `slsi,slsi_ts` @ `0x48` (`y792_o1.bin`) |
| Touch power | S2DOS05 sub-PMIC (`0x60`) | S2MPS23 LDO27 (`1.8V`) & LDO21 (`3.0V`, boot-on) |
| Battery design | 4800 mAh | 4000 mAh |
| Haptics | Cirrus CS40L25A (`0x40`) | MAX77705 vibrator |
| Wi-Fi / BT | BCM4375B1 (PCIe + UART) | BCM4375B1 (PCIe + UART) |
| Storage / Partitions | UFS 3.1 (`boot=sda13`, `userdata=sda34`) | UFS 3.1 (`boot=sda13`, `userdata=sda34`) |
| Memory / Reserved | 8 GB RAM, `fb@fa000000`, `ramoops@8f000000` | Identical layout |

## Build

Requires `aarch64-linux-gnu-gcc`, `dtc`, `bc`, `bison`, `flex`, `openssl`, `pahole`, `xz`, `python3`.

```sh
# 1. Clone pinned mainline kernel base into linux/
git clone --depth 1 --revision e767a4ea70a3992c37ed604157d32f0dfbf9b1e3 \
  https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git linux

# 2. Build Image, DTB, and boot-o1s-mainline.img
STOCK=reference/o1s-dump/boot-lineage.img ./tools/build.sh
```

## Safety

Only ever flash the `boot` partition (`/dev/block/by-name/boot`). Never write `sboot`, `pit`, `modem`, or `efs`. No proprietary firmware or personal data is included in this repository (see [`firmware/README.md`](firmware/README.md)).

## License

GPL-2.0 — see [`LICENSE`](LICENSE).
