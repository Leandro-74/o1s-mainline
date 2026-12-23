# Project Status

## Current State
Mainline Linux `7.3.0-rc5+` boots natively on Samsung Galaxy S21 (`SM-G991B`, `o1s`) directly from UFS (`/dev/sda34`, `104 GiB` `ext4`) into **Arch Linux ARM + GNOME 51.2 (GDM)** with SSH over USB (`10.21.0.2`) and Wi-Fi (`wlp1s0`).

### Hardware Verification (`o1s` / SM-G991B)
- **Working:**
  - 8 CPUs (4× Cortex-A55, 3× Cortex-A78, 1× Cortex-X1) and ~5.6 GiB usable RAM, plus 2 GiB `lz4` ZRAM swap (`swappiness=100`, `page-cluster=0`)
  - CPU DVFS (`t2s_acpm_cpufreq.ko`, synchronous `schedutil`, `live_dvfs=1`): verified under 8-core load (`1482 / 2288 / 2600 MHz`, peak `big` 80 °C, clean return to `177 MHz`, zero crashes)
  - Native UFS 3.1 storage (`/dev/sda34` mounted as `/` `ext4`)
  - Display scanout (`exynos2100-scanout`: `card1-DSI-1` + `card1-DP-1`) and backlight (`s6e3fab-bl`)
  - Mali-G78 GPU kernel driver (`panfrost 1.6.0`, `/dev/dri/renderD128`) + ACPM GPU devfreq (`clk-t2s-acpm-gpu.ko`, 9 OPPs `130–858 MHz`, `userspace` step `403 ↔ 585 MHz` verified) + `fdinfo` profiling enabled (`profiling=1`); stock Mesa 26.3.1 reports `Mali-G78 MC14 (Panfrost)` (GL 3.1 / GLES 3.1)
  - Onboard stereo speakers via AP-direct ABOX2100 (`exynos2100_abox_rproc.ko`, `snd-soc-exynos2100-abox2.ko direct_rdma=1`, `exynos2100-vts-slif.ko`, `t2s-audio-machine.ko`, `cs35l41` at `6-0040`/`6-0041`, low-bank `abox_rmem` verified; both top and bottom speakers audible in stereo L/R test)
  - PN547 NFC (`nfc0`, `t2s-nfc-poll.py`): clean `DEV_UP`, RF config blocks sent, zero PLL-unlock NTF, real physical contactless ISO-DEP card read verified (7-byte UID, `sel_res=20`)
  - Clean stay-off `poweroff` (`t2s_poweroff`, ACPM ch 2): verified staying powered off both with VBUS present and on battery without VBUS
  - Multi-touch (`slsi_ts` at `4-0048`, `sec_touchscreen`, powered by S2MPS23 LDO27 `1.8V` and S2MPS24 LDO21 `3.0V`)
  - Wi-Fi (`wlp1s0`, BCM4375B1 PCIe Gen1 x1, firmware `18.41.117`) and Bluetooth (`hci0`, BCM4375B1 UART, SEMCO patch) via `o1s-wireless-rebind.service` (including direct `brcmfmac` bind fallback after failed pre-rootfs probe)
  - Battery, USB-PD charging, and MUIC (`max170xx_battery`, `max77705-charger`, `t2s-max77705-muic`)
  - Rear LED torch (`s2mpb02`), power key (`s2mps23`), volume keys (`gpio-keys-polled`), ACPM thermal zones, `ramoops@9a000000` pstore, USB CDC Ethernet + ACM serial (`serial-getty@ttyGS0` with `--wait-cr` + `TTYReset=no` drop-in)
- **Desktop / Headless:** GNOME 51.2 + GDM + NetworkManager (`usb0` kept unmanaged) + BlueZ + PipeWire installed and active; headless by default (#8).

## Verification Records
| System | Commit | Checks Run | Result |
| --- | --- | --- | --- |
| Arch Linux (`x86_64`) host | `579bb03` (`beta`) | `bash -n tools/install-headless.sh tools/install-provisioning.sh rootfs/rootfs.sh.in`, `./tools/build.sh` (`Image` `ebfc4721…`, DTB `456474d5…`, `boot-o1s-mainline.img` `47215723…`) | Pass |
| Galaxy S21 (`SM-G991B`, `aarch64`) | `6778261` (`main`) | Native `boot` (`/dev/sda13`) flash + sha256 readback, `ramoops@9a000000`, #5 GPU devfreq/profiling/ZRAM, #6 `schedutil` `live_dvfs=0` & `live_dvfs=1` 8-core load, #7 idempotent `install-provisioning.sh` + wireless rebind boot, #10 `poweroff` with & without VBUS, #11 ABOX stereo L/R speakers, #12 NFC `DEV_UP` + physical ISO-DEP card read | Pass |
| Galaxy S21 (`SM-G991B`, `aarch64`) | `579bb03` (`beta`, #8 WIP) | Native `boot` (`/dev/sda13`) flash + sha256 readback (`47215723…`), `serial-getty@ttyGS0` `--wait-cr` + `TTYReset=no` (restart `15.45s` → `31ms`, zero PID 1 deadlock on reboot with hub attached, instant Wi-Fi SSH), EDID descriptor offset fix (Mutter matches `/etc/xdg/monitors.xml` `AOC 24B30HM2` / `27ZQ3XA002499`, `DP-1` sole primary & `DSI-1` disabled), dedicated blank fb at `0xfa000000` (`DP-1` allocates `0xfb000000+`), dynamic 1-lane `tu_off` (`TUINT=26`, `vidtest` + GNOME visible on external monitor in 1-lane HBR2 with GPU at `585 MHz`) | Partial (#8 WIP on `beta`) |

## Next Steps
- **#8 (External DP-out & headless watcher, `beta` branch):**
  - Handle hub `DP Attention` (`PD event 0x11`, ~5s after initial modeset) which downgrades `MAX_LANE_COUNT` from 2 → 1: re-trigger DP link training / modeset automatically instead of requiring manual `vidtest`.
  - Zero `/dev/fb0` inside `blank_internal_panel()` (after unbinding `vtcon1`) so pre-unbind `fbcon` text is erased to pure black on the OLED panel.
  - Verify GNOME display quality (no artifacts) and controlled unplug/replug recovery on `DP-1`.
  - Keep DWC3 `host` role switching disabled while DP-out is active (already removed from `o1s-headless-display`; optionally guard in kernel).
- **#5 / #3:** confirm no scanout black strobing under active desktop compositing and retest USB 2.0 hub + full-speed HID device (#3).
- **#13 / #14 / #15:** post-merge follow-ups — note for #13 that `clk_req` IRQ did not log during real NFC card read on `o1s` (card read succeeded regardless via `0301-nxp-nci-clock-cfg.patch`); #14 ABOX2 capture/playback state sharing; #15 cpufreq ceiling / minor polish.
- Optional follow-ups: MUIC fixed-PDO fast-charge port (`UPSTREAM.md` 3.15), building `nvtop` from patch, bundling built `.ko`/polld into tarball provisioning.

## Blockers
- External DP-out stability (#8, on `beta`): hub sends `DP Attention` ~5s after initial modeset downgrading 2 lanes → 1 lane (needs automatic retrain), pre-unbind `fbcon` text remains on `/dev/fb0` until zeroed, replug recovery needs verification, and DWC3 `host` role switch while DP-out is active hard-hangs the shared Combo PHY.
- Stock Samsung EL2 hypervisor reserves ~1.42 GiB RAM (`el2_earlymem`) and prevents KVM (containers via namespaces/cgroups work).
- Onboard microphone remains parked upstream (Bluetooth A2DP and USB audio work).
- No thermal trips are wired to cpufreq/devfreq yet.
- `CONFIG_USER_NS` is absent (`PrivateUsers=` services such as `colord`/`upower` fail) and `CONFIG_CGROUP_PIDS` is absent (`pids.max` ignored by systemd).
