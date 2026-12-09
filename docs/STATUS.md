# Project Status

## Current State
Mainline Linux `7.3.0-rc5+` boots natively on Samsung Galaxy S21 (`SM-G991B`, `o1s`) into Arch Linux ARM with SSH over USB (`10.21.0.2`).

### Hardware Verification (`o1s` / SM-G991B)
- **Working:** 8 CPUs (4× A55, 3× A78, 1× X1), ~5.6 GiB usable RAM, UFS 3.1 (`/dev/sda1`..`sda34`), Mali-G78 GPU (`panfrost` + `/dev/dri/renderD128`), `exynos2100-scanout` (`DSI-1` + `DP-1`), `s6e3fab-bl` backlight, MAX77705 charger/fuel gauge/MUIC, S2MPB02 torch, S2MPS23 power key, volume keys, ACPM thermal zones, USB CDC Ethernet + ACM serial.
- **Detected, awaiting firmware copy to rootfs:** BCM4375B1 Wi-Fi (PCIe Gen1 x1 link up) and BCM4375B1 Bluetooth (`hci0` on `ttySAC1`).
- **In progress:** Touchscreen (`slsi_ts` at `4-0048`) — requires enabling S2MPS23 LDO21 (`3.0V`) and LDO27 (`1.8V`) via ACPM (#2).

## Verification Records
| System | Commit | Checks Run | Result |
| --- | --- | --- | --- |
| Arch Linux (`x86_64`) host | `e6e85e3` | `./tools/build.sh` (kernel `Image`, `exynos2100-o1s.dtb`, `boot-o1s-mainline.img`) | Pass |
| Galaxy S21 (`SM-G991B`, `aarch64`) | `e6e85e3` | Live boot to Arch Linux ARM (`tmpfs`) + SSH hardware audit | Pass (touchscreen tracked in #2) |

## Next Steps
- #1 — Add project `AGENTS.md`, documentation skeleton, `CHANGELOG.md`, and README pair.
- #2 — Enable S2MPS23 LDO21 and LDO27 regulators for `o1s` touchscreen.
- Install persistent Arch Linux ARM + firmware + Mesa Panfrost G78 + GNOME on native `ext4` `/dev/sda34`.

## Blockers
- None for core bring-up. Stock EL2 hypervisor reserves ~1.42 GiB RAM (`el2_earlymem`) and prevents KVM (containers via namespaces/cgroups work).
