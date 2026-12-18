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
| Arch Linux (`x86_64`) via WSL (`beta` branch) | `f9f72f9` (#10) | Full `tools/build.sh` harness on pinned `e767a4ea` tree (dummy stock image + placeholder firmware, compile only): `Image`, modules (incl. `t2s_poweroff`), DTB, packed boot image | Pass (compile baseline) |
| Arch Linux (`x86_64`) via WSL (`beta` branch) | `dfab44a` (#5/#6/#7/#11/#12) | Same harness with all beta patches (`0001`-`0008`, `0099`, `0100`, `0101`, `0200`, `0300`-`0303`), config asserts (`schedutil`, GPU devfreq, ABOX off, audio modules), DTB asserts (DWC3 quirk); `Image` sha256 `39152f0c…` | Pass (compile only; dummy stock/firmware placeholders — rebuild with real reference image before flashing) |
| Arch Linux (`x86_64`) via WSL (`beta` branch) | `27a703e` (pre-merge review fixes) | Same full harness after review fixes (fw-hook gate, ramoops move, QCH `late_initcall`+SYSPOWER check, SLOG PA, vts-slif NULL check, CRLF BBD restore, pushroot/gpu-profile fixes); `Image` sha256 `79435522…` | Pass (compile only; dummy stock/firmware placeholders) |
| Arch Linux (`x86_64`) via WSL (`beta` branch) | `7a66259` (final pre-merge) | Same full harness after stub pstore relocation fix (ramoops `0x9a000000`) and round-3 clean review; `Image` sha256 `19beabc2…`, DTB unchanged `456474d5…` | Pass (compile only; dummy stock/firmware placeholders) |

## Next Steps
- Validate the `beta` branch on device (handset currently unavailable): rebuild on the Arch host with the real stock boot image and firmware blobs, flash `boot` only, then run each acceptance list — #10 poweroff with/without VBUS, #5 strobe/fdinfo/devfreq-under-load/ZRAM + hub retest (#3), #6 display-only first boot then fixed/`schedutil` soak before flipping `live_dvfs=1`, #11 both amps (verify `abox_rmem` bank against stock DTB before flashing), #12 clean DEV_UP + real tag read, #7 fresh-install Wi-Fi/BT + installer convergence. Then merge `beta` into `main` and close #5/#6/#7/#10/#11/#12.
- Verify headless mode with a physical DP/HDMI monitor attached (#8): GNOME must come up on the external display with the phone panel dark; DP-out on `o1s` is not yet hardware-confirmed. Also increase the watcher GDM retry backoff: the forced-DP simulation crash-looped mutter (no sink on the other end) and wedged D-Bus jobs for minutes.
- Optional follow-ups not yet implemented: MUIC fixed-PDO fast-charge port (`UPSTREAM.md` 3.15), building `nvtop` from patch (Phase 5), bundling built `.ko`/polld into tarball provisioning instead of the `pushroot` copy step (#7 polish).

## Blockers
- Stock Samsung EL2 hypervisor reserves ~1.42 GiB RAM (`el2_earlymem`) and prevents KVM (containers via namespaces/cgroups work).
- Onboard ABOX speakers: AP-direct stack ported on `beta` (#11, compile-verified only); on-device validation pending, and the `abox_rmem` low-bank change must be checked against the stock live DTB before flashing. The onboard mic remains parked upstream. Bluetooth A2DP and USB audio work meanwhile.
- CPU DVFS: v4 synchronous `schedutil` ported on `beta` (#6) but ships display-only (`live_dvfs=0`) until the on-device soak validates thermals; flipping to `live_dvfs=1` is a post-validation commit. No thermal trips are wired to cpufreq/devfreq in either tree.
- PN547 NFC: end-to-end fix ported on `beta` (#12, compile-verified only); on-device validation (clean DEV_UP, no PLL-unlock NTF, real tag) pending.
- `CONFIG_USER_NS` is absent, so `PrivateUsers=` services fail to start (`colord`, `upower` currently `failed`); `CONFIG_CGROUP_PIDS` is absent (`pids.max` ignored by systemd).
