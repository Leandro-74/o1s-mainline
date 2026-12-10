# Project Status

## Current State
Mainline Linux `7.3.0-rc5+` boots natively on Samsung Galaxy S21 (`SM-G991B`, `o1s`) directly from UFS (`/dev/sda34`, `104 GiB` `ext4`) into **Arch Linux ARM + GNOME 51.2 (GDM)** with SSH over USB (`10.21.0.2`).

### Hardware Verification (`o1s` / SM-G991B)
- **Working:**
  - 8 CPUs (4× Cortex-A55, 3× Cortex-A78, 1× Cortex-X1) and ~5.6 GiB usable RAM
  - Native UFS 3.1 storage (`/dev/sda34` mounted as `/` `ext4`)
  - Display scanout (`exynos2100-scanout`: `card2-DSI-1` + `card2-DP-1`) and backlight (`s6e3fab-bl`)
  - Mali-G78 GPU kernel driver (`panfrost 1.6.0`, `/dev/dri/renderD128`); stock Mesa 26.3.1 reports `Mali-G78 MC14 (Panfrost)` (GL 3.1 / GLES 3.1), so no custom Mesa build is needed
  - Multi-touch (`slsi_ts` at `4-0048`, `sec_touchscreen` `event5`, powered by S2MPS23 LDO27 `1.8V` and S2MPS24 LDO21 `3.0V`)
  - Wi-Fi (`wlp1s0`, BCM4375B1 PCIe Gen1 x1, firmware `18.41.117`) and Bluetooth (`hci0`, BCM4375B1 UART, SEMCO patch) via `o1s-wireless-rebind.service`
  - Battery, USB-PD charging, and MUIC (`max170xx_battery`, `max77705-charger`, `t2s-max77705-muic`)
  - Rear LED torch (`s2mpb02`), power key (`s2mps23`), volume keys (`gpio-keys-polled`), ACPM thermal zones, USB CDC Ethernet + ACM serial
- **Desktop:** GNOME 51.2 + GDM + NetworkManager (`usb0` kept unmanaged) + BlueZ + PipeWire installed and active; headless by default (issue #8) — GDM starts only when an external DP monitor is attached.

## Verification Records
| System | Commit | Checks Run | Result |
| --- | --- | --- | --- |
| Arch Linux (`x86_64`) host | `265474a` | `bash -n tools/build.sh`, `python3 -m py_compile bootloader/pack.py`, kernel `Image`, `exynos2100-o1s.dtb`, `boot-o1s-mainline.img` | Pass |
| Galaxy S21 (`SM-G991B`, `aarch64`) | `265474a` | Native UFS `/dev/sda34` boot, touchscreen (`sec_touchscreen`), Wi-Fi (`wlp1s0`), Bluetooth (`hci0`), GDM/GNOME active | Pass |
| Windows host (docs only) | `522da0f` | `git diff --check`, internal docs link check, upstream blob/commit comparison for `docs/UPSTREAM.md` | Pass |
| Galaxy S21 (`SM-G991B`, `aarch64`) | `205fc56` | Headless install applied on-device; reboot verified (`gdm` inactive, watcher active, backlight 0, vtcon unbound, SSH up). Forced-DP simulation aborted: mutter timed out/crashed without a real sink; physical monitor test pending (#8) | Pass (headless), DP pending |

## Next Steps
- Verify headless mode with a physical DP/HDMI monitor attached (#8): GNOME must come up on the external display with the phone panel dark; DP-out on `o1s` is not yet hardware-confirmed. Also increase the watcher GDM retry backoff: the forced-DP simulation crash-looped mutter (no sink on the other end) and wedged D-Bus jobs for minutes.
- Phase 1 port from [`UPSTREAM.md`](UPSTREAM.md) section 6 (#5): scanout flip queue + 64-bit DMA mask, Panfrost fdinfo fallback + `gpu-profile`, GPU 600 MHz report clock, ZRAM; rebuild also lands the DWC3 quirks (#3) for hub retest.
- Phase 2 port (`UPSTREAM.md` 3.7, #6): ACPM cpufreq as a recompiled module, `live_dvfs=0` first, fixed frequencies only.
- Script the `o1s-wireless-rebind.service` and `10-unmanage-usb0.conf` provisioning into `rootfs/rootfs.sh.in`, and install the cpufreq module/ZRAM units on existing installs (#7).

## Blockers
- Stock Samsung EL2 hypervisor reserves ~1.42 GiB RAM (`el2_earlymem`) and prevents KVM (containers via namespaces/cgroups work).
- Onboard ABOX DSP speakers/mic remain upstream `t2s` work in progress (parked at the DSP fault; Bluetooth A2DP and USB audio work). On `o1s` the missing `abox_tplg.bin` additionally spams the log and stalls boot workers — ship the topology or disable ABOX by default.
- CPU DVFS is not yet ported: no cpufreq driver is registered and the built module is never installed/loaded; upstream also found that frequency *transitions* corrupt userspace, so only fixed frequencies are safe to ship (`UPSTREAM.md` 3.7).
- `CONFIG_USER_NS` is absent, so `PrivateUsers=` services fail to start (`colord`, `upower` currently `failed`); `CONFIG_CGROUP_PIDS` is absent (`pids.max` ignored by systemd).
