# Project Status

## Current State
Mainline Linux `7.3.0-rc5+` boots natively on Samsung Galaxy S21 (`SM-G991B`, `o1s`) directly from UFS (`/dev/sda34`, `104 GiB` `ext4`) into **Arch Linux ARM + GNOME 50 (GDM)** with SSH over USB (`10.21.0.2`).

### Hardware Verification (`o1s` / SM-G991B)
- **Working:**
  - 8 CPUs (4× Cortex-A55, 3× Cortex-A78, 1× Cortex-X1) and ~5.6 GiB usable RAM
  - Native UFS 3.1 storage (`/dev/sda34` mounted as `/` `ext4`)
  - Display scanout (`exynos2100-scanout`: `card2-DSI-1` + `card2-DP-1`) and backlight (`s6e3fab-bl`)
  - Mali-G78 GPU kernel driver (`panfrost 1.6.0`, `/dev/dri/renderD128`)
  - Multi-touch (`slsi_ts` at `4-0048`, `sec_touchscreen` `event5`, powered by S2MPS23 LDO27 `1.8V` and S2MPS24 LDO21 `3.0V`)
  - Wi-Fi (`wlp1s0`, BCM4375B1 PCIe Gen1 x1, firmware `18.41.117`) and Bluetooth (`hci0`, BCM4375B1 UART, SEMCO patch) via `o1s-wireless-rebind.service`
  - Battery, USB-PD charging, and MUIC (`max170xx_battery`, `max77705-charger`, `t2s-max77705-muic`)
  - Rear LED torch (`s2mpb02`), power key (`s2mps23`), volume keys (`gpio-keys-polled`), ACPM thermal zones, USB CDC Ethernet + ACM serial
- **Desktop:** GNOME 50 + GDM + NetworkManager (`usb0` kept unmanaged) + BlueZ + PipeWire installed and active.

## Verification Records
| System | Commit | Checks Run | Result |
| --- | --- | --- | --- |
| Arch Linux (`x86_64`) host | `265474a` | `bash -n tools/build.sh`, `python3 -m py_compile bootloader/pack.py`, kernel `Image`, `exynos2100-o1s.dtb`, `boot-o1s-mainline.img` | Pass |
| Galaxy S21 (`SM-G991B`, `aarch64`) | `265474a` | Native UFS `/dev/sda34` boot, touchscreen (`sec_touchscreen`), Wi-Fi (`wlp1s0`), Bluetooth (`hci0`), GDM/GNOME 50 active | Pass |

## Next Steps
- Build and install Mesa with `mesa/patch_mesa_g78.py` on-device for full hardware-accelerated Panfrost Mali-G78 rendering (if stock Arch `mesa 26.1.6` falls back to `llvmpipe`).
- Upstream/script the `o1s-wireless-rebind.service` and `10-unmanage-usb0.conf` provisioning into `rootfs/rootfs.sh.in` (track in a new issue).

## Blockers
- Stock Samsung EL2 hypervisor reserves ~1.42 GiB RAM (`el2_earlymem`) and prevents KVM (containers via namespaces/cgroups work).
- Onboard ABOX DSP speakers/mic and CPU DVFS remain upstream `t2s` work in progress (Bluetooth A2DP and USB audio work).
