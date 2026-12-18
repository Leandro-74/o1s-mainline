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
| Windows host (docs only) | `308ffad` | `git diff --check`, internal docs link check, upstream commit-by-commit audit `f473778..9fa628b` (audio, DVFS/GPU, NFC/TEE, camera/modem/poweroff, file-level divergence) with local spot-checks | Pass |

## Next Steps
- Land the P0 quick wins (#10): `0100 -text` CRLF guard in `.gitattributes`, ACPM `dev_info`->`dev_dbg` log silence (prerequisite for dynamic governors), and the stay-off poweroff port from upstream `4969499`.
- Verify headless mode with a physical DP/HDMI monitor attached (#8): GNOME must come up on the external display with the phone panel dark; DP-out on `o1s` is not yet hardware-confirmed. Also increase the watcher GDM retry backoff: the forced-DP simulation crash-looped mutter (no sink on the other end) and wedged D-Bus jobs for minutes.
- Phase 1 port from [`UPSTREAM.md`](UPSTREAM.md) section 6 (#5): scanout list flip queue + 64-bit DMA mask, Panfrost fdinfo fallback + `gpu-profile`, GPU ACPM devfreq starting at 585 MHz, ZRAM; rebuild also lands the DWC3 quirks (#3) for hub retest.
- Phase 2 port (#6, revised per `UPSTREAM.md` 3.12): ACPM cpufreq v4 synchronous driver as a recompiled module with patch `0008`, `schedutil` default, `live_dvfs=0` first; requires #10.
- Port onboard speakers (#11): stage 0 disables vendor ABOX (kills the `abox_tplg.bin` storm/stalls), then the staged AP-direct stack (`UPSTREAM.md` 3.11).
- Port PN547 NFC end-to-end fixes and userspace tools (#12, `UPSTREAM.md` 3.13).
- Script the `o1s-wireless-rebind.service` and `10-unmanage-usb0.conf` provisioning into `rootfs/rootfs.sh.in`, and install the cpufreq module/ZRAM units on existing installs (#7).

## Blockers
- Stock Samsung EL2 hypervisor reserves ~1.42 GiB RAM (`el2_earlymem`) and prevents KVM (containers via namespaces/cgroups work).
- Onboard ABOX speakers are not yet ported on `o1s` (#11): upstream abandoned the vendor DSP path and ships a working AP-direct speaker stack on `t2s` (`UPSTREAM.md` 3.11); the onboard mic remains parked upstream. On `o1s` the missing `abox_tplg.bin` additionally spams the log and stalls boot workers — stage 0 of #11 (disable vendor ABOX) removes that without the topology blob. Bluetooth A2DP and USB audio work meanwhile.
- CPU DVFS is not yet ported on `o1s` (#6): no cpufreq driver is registered and the built module is never installed/loaded. Upstream superseded the fixed-frequencies-only conclusion — the corruption was the old step-worker driver pipelining ACPM requests, and HEAD ships `schedutil` (`UPSTREAM.md` 3.12); the port requires the #10 ACPM log silence first. No thermal trips are wired to cpufreq/devfreq in either tree.
- PN547 NFC does not answer on `o1s` (probe reads fail `-121`); upstream fixed the same symptoms end-to-end on 2026-12-15 (`UPSTREAM.md` 3.13) — port tracked as #12.
- `CONFIG_USER_NS` is absent, so `PrivateUsers=` services fail to start (`colord`, `upower` currently `failed`); `CONFIG_CGROUP_PIDS` is absent (`pids.max` ignored by systemd).
