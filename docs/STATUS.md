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
  - Rear LED torch (`s2mpb02`), power key (`s2mps23`), volume keys (`gpio-keys-polled`), ACPM thermal zones, `ramoops@9a000000` pstore, USB CDC Ethernet + ACM serial
- **Desktop / Headless:** GNOME 51.2 + GDM + NetworkManager (`usb0` kept unmanaged) + BlueZ + PipeWire installed and active; headless by default (#8).

## Verification Records
| System | Commit | Checks Run | Result |
| --- | --- | --- | --- |
| Arch Linux (`x86_64`) host | `6778261` | `./bootloader/build.sh` (pstore `0x9a000000`), clean `linux/` reset, full `./tools/build.sh` with real `boot-lineage.img` + firmware blobs (`Image` `db2f51b1…`, DTB `456474d5…`, `boot-o1s-mainline.img` `9d4365d1…`, 6 `.ko` modules) | Pass |
| Galaxy S21 (`SM-G991B`, `aarch64`) | `6778261` | Native `boot` (`/dev/sda13`) flash + sha256 readback, `ramoops@9a000000`, #5 GPU devfreq/profiling/ZRAM, #6 `schedutil` `live_dvfs=0` & `live_dvfs=1` 8-core load, #7 idempotent `install-provisioning.sh` + wireless rebind boot, #10 `poweroff` with & without VBUS, #11 ABOX stereo L/R speakers, #12 NFC `DEV_UP` + physical ISO-DEP card read | Pass |
| Galaxy S21 (`SM-G991B`, `aarch64`) | `6778261` | #8 external HDMI/DP-out via powered USB-C hub (`VID=0x057e`, AOC `24B30HM2` 1080p60): DP Alt Mode pin D + AUX EDID read + 2-lane HBR2 link training (`DPCD 0x202=0x77`, `0x204=0x01`) + `DECON2` 59.75 fps active, but `DPCD 0x205=0x00` / `MVID_MON=0x0` / `INT0=0x80` (monitor reports no signal); also isolated MUIC VDM trigger miss on `DR_SWAP`, missing `drm_connector_update_edid_property()`, and 1-lane CR mask bug | In progress (#8) |

## Next Steps
- **#8 (External DP-out & headless watcher):** fix the three confirmed DP-out bugs (`t2s_max77705_muic.c` VDM trigger on `DR_SWAP`, `drm_connector_update_edid_property()` + `c->probed_modes` in `exynos2100_scanout.c`, 1-lane CR mask in `t2s_dp_probe.c`), then debug why `DPCD 0x205` (`SINK_STATUS`) stays `0x00` with `MVID_MON=0x0` / `INT0=0x80` on `o1s` so the external monitor displays picture cleanly; also increase GDM retry backoff in `o1s-headless-display`.
- **#5 / #3:** confirm no scanout black strobing under active desktop compositing (once #8 displays picture) and retest USB 2.0 hub + full-speed HID device (#3).
- **#13 / #14 / #15:** post-merge follow-ups — note for #13 that `clk_req` IRQ did not log during real NFC card read on `o1s` (card read succeeded regardless via `0301-nxp-nci-clock-cfg.patch`); #14 ABOX2 capture/playback state sharing; #15 cpufreq ceiling / minor polish.
- Optional follow-ups: MUIC fixed-PDO fast-charge port (`UPSTREAM.md` 3.15), building `nvtop` from patch, bundling built `.ko`/polld into tarball provisioning.

## Blockers
- External DP-out video output (#8): link trains at HBR2×2 and `DECON2` scans out 1080p60, but the sink reports `DPCD 0x205=0x00` (`RECEIVE_PORT_0_STATUS=0`) and the monitor shows no signal.
- Stock Samsung EL2 hypervisor reserves ~1.42 GiB RAM (`el2_earlymem`) and prevents KVM (containers via namespaces/cgroups work).
- Onboard microphone remains parked upstream (Bluetooth A2DP and USB audio work).
- No thermal trips are wired to cpufreq/devfreq yet.
- `CONFIG_USER_NS` is absent (`PrivateUsers=` services such as `colord`/`upower` fail) and `CONFIG_CGROUP_PIDS` is absent (`pids.max` ignored by systemd).
