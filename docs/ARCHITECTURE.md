# Architecture

## Boot Flow
1. Samsung S-Boot (LK) initializes DRAM, EL3/EL2 firmware, and the `s6e3fab` AMOLED panel (`1080x2400`, framebuffer at `0xfa000000`), then loads the `boot` partition (`sda13`).
2. `bootloader/stub.bin` (packed into the `boot` image by `bootloader/pack.py`) unmasks DECON hardware trigger and jumps to the mainline `aarch64` kernel `Image` with our custom `exynos2100-o1s.dtb`.
3. The embedded initramfs (`rootfs/init.c` + `rootfs/rootfs.sh.in`) brings up the USB composite gadget (`usb0` at `10.21.0.2/24` + `ttyGS0`), waits for UFS (`/dev/sda34`), and mounts the rootfs in order:
   - Native `ext4` root directly on `/dev/sda34`
   - Dual-boot loop image `/android/linux/rootfs.img` on `f2fs` `/dev/sda34`
   - Safe recovery fallback: `tmpfs` tarball streamed over TCP port `2324`
4. Headless by default: the internal panel is blanked in the initramfs and the default target is `multi-user.target` (SSH only). The `o1s-headless-display` watcher (`rootfs/rootfs.sh.in`, `tools/install-headless.sh`) starts GDM with autologin only when an external USB-C DP monitor with EDID is attached, using a generated `/etc/xdg/monitors.xml` that disables the internal `DSI-1`; on disconnect it stops GDM again.

## Repository Layout
- `bootloader/` — AArch64 boot stub (`stub.S`, `stub.c`, `stub.ld`) and Android boot image packer (`pack.py`).
- `kernel/dts/exynos2100-o1s.dts` — Device tree for Samsung Galaxy S21 (`SM-G991B`, `o1s`).
- `kernel/patches/` — Mainline Linux `7.3-rc5` patches (`0001`–`0005` + `0100-t2s-intree.patch`).
- `kernel/drivers/` — Out-of-tree Exynos 2100 drivers (UFS, ACPM PMIC/RTC/keys/regulators, USB2 PHY, S6E3FAB backlight, MAX77705 MUIC, S2MPB02 torch, DisplayPort-out).
- `kernel/config/` — Kernel config fragments merged on top of `tinyconfig`.
- `rootfs/` — Minimal PID 1 (`init.c`) and rootfs mount/bootstrap script (`rootfs.sh.in`).
- `mesa/` — Panfrost Mali-G78 patch helper (`patch_mesa_g78.py`).
- `tools/` — Native host build script (`build.sh`) and flashing helpers (`flash.sh`, `pushroot.sh`).
- `firmware/` — Documentation of required device-extracted firmware (no blobs committed).

## Key `o1s` vs `t2s` Invariants
- Display DDIC is `s6e3fab` (`s6e3fab_unbound1_a3_s0`, `1080x2400`).
- Touchscreen (`slsi,slsi_ts` at `hsi2c_8` `0x48`, `y792_o1.bin`) is powered by S2MPS23 LDO27 (`1.8V`, ACPM speedy channel 0, reg `0x5f`) and S2MPS24 LDO21 (`3.0V`, ACPM speedy channel 1, reg `0x54`), not S2DOS05.
- Battery design capacity is `4000 mAh` (`4000000 uAh`).
- Haptics uses MAX77705 vibrator rather than Cirrus CS40L25A.
- Wi-Fi/BT (`BCM4375B1`), UFS (`sda13` boot, `sda34` userdata), memory map, and DisplayPort-out match `t2s`.
