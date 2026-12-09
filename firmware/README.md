# Firmware (SM-G991B / o1s)

No proprietary blobs are shipped in this repository. Extract the following files
from your own SM-G991B (`/vendor/firmware/`) and place them locally:

| File(s) | Needed for | Destination on device |
| --- | --- | --- |
| `firmware/brcm/bcmdhd_sta.bin_b1`, `bcmdhd_clm.blob`, `nvram.txt_*` | BCM4375B1 Wi-Fi | `/lib/firmware/brcm/` |
| `firmware/brcm/bcm4375B1_semco_sem.hcd`, `bcm4375B1_murata.hcd` | BCM4375B1 Bluetooth | `/lib/firmware/brcm/` |
| `firmware/tsp/y792_o1.bin` | SLSI Touchscreen (`y792_o1.bin`) | `/lib/firmware/` |

Do not commit any firmware binaries or NVRAM files (they are excluded by `.gitignore`).
