#!/bin/bash
# install-provisioning.sh - converge a running o1s install with the subset
# of provisioning that needs no other files present:
#   * o1s-wireless-rebind.service (BCM4375 Wi-Fi/BT rebind after rootfs)
#   * NetworkManager unmanaged usb0 (USB recovery path stays ours)
#   * logind HandlePowerKey=suspend drop-in
#   * gpu-profile.service (Panfrost profiling) + zram-setup.service/sysctls
#   * serial-getty@ttyGS0 wait-cr drop-in (avoids PID 1 deadlock when unplugged)
# Existing native-ext4 installs have no in-place rootfs provisioning pass
# (rootfs.sh.in exits early on ROOTBOOT), so the units are written here
# directly. The remaining units (GPU devfreq pin, cpufreq, audio, NFC)
# arrive with fresh tarball provisioning; their .ko/polld payloads are
# pushed by pushroot.sh.
# The unit text below is duplicated from rootfs/rootfs.sh.in - keep both
# in sync (same convention as tools/install-headless.sh).
#
# Run ON the device as root (or via sudo):  ./install-provisioning.sh
# Idempotent: re-running rewrites the same files and re-enables the unit.
set -eu

fail() { echo "install-provisioning: $*" >&2; exit 1; }
[ "$(id -u)" = 0 ] || fail "run as root (sudo $0)"

mkdir -p /etc/systemd/system/multi-user.target.wants \
         /etc/systemd/system/serial-getty@ttyGS0.service.d \
         /etc/NetworkManager/conf.d \
         /etc/systemd/logind.conf.d

cat > /etc/systemd/system/serial-getty@ttyGS0.service.d/10-o1s-wait-cr.conf <<'GS'
[Service]
Type=simple
TTYReset=no
ExecStart=
ExecStart=-/usr/bin/agetty --wait-cr --noreset --noclear --keep-baud 115200,57600,38400,9600 - ${TERM}
GS

cat > /etc/systemd/system/o1s-wireless-rebind.service <<'WR'
[Unit]
Description=Rebind BCM4375 Wi-Fi/BT after rootfs mount (first probe ran pre-rootfs)
After=local-fs.target
ConditionPathExists=/sys/bus/pci/devices/0000:01:00.0

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/sh -c 'DEV=/sys/bus/pci/devices/0000:01:00.0; if [ -e "$DEV/driver" ]; then DRV=$(basename "$(readlink "$DEV/driver")"); echo 0000:01:00.0 > "$DEV/driver/unbind" 2>/dev/null || true; sleep 1; echo 0000:01:00.0 > "/sys/bus/pci/drivers/$DRV/bind" 2>/dev/null || true; else echo 0000:01:00.0 > /sys/bus/pci/drivers/brcmfmac/bind 2>/dev/null || true; fi; for d in /sys/bus/platform/drivers/hci_uart/* /sys/bus/serial/drivers/hci_uart/*; do [ -e "$d/driver/unbind" ] || continue; n=$(basename "$d"); echo "$n" > "$d/driver/unbind" 2>/dev/null || true; sleep 1; echo "$n" > "$d/driver/bind" 2>/dev/null || true; done; true'

[Install]
WantedBy=multi-user.target
WR

cat > /etc/NetworkManager/conf.d/10-unmanage-usb0.conf <<'NM'
[keyfile]
unmanaged-devices=interface-name:usb0
NM

cat > /etc/systemd/logind.conf.d/10-o1s-powerkey.conf <<'LK'
[Login]
HandlePowerKey=suspend
LK

cat > /etc/systemd/system/gpu-profile.service <<'GP'
[Unit]
Description=Enable Panfrost fdinfo engine stats for GPU monitoring
After=systemd-udev-settle.service o1s-gpu-devfreq.service
Wants=o1s-gpu-devfreq.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/sh -c "for i in $(seq 1 30); do for f in /sys/class/drm/card*/device/profiling; do [ -e $f ] && echo 1 > $f && exit 0; done; sleep 1; done; true"

[Install]
WantedBy=multi-user.target
GP

cat > /etc/systemd/system/zram-setup.service <<'ZR'
[Unit]
Description=ZRAM swap (2GiB, lz4)
After=local-fs.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/sh -c 'echo lz4 > /sys/block/zram0/comp_algorithm; echo 2G > /sys/block/zram0/disksize; mkswap /dev/zram0; swapon -p 100 /dev/zram0'

[Install]
WantedBy=multi-user.target
ZR

mkdir -p /etc/sysctl.d
printf 'vm.swappiness=100\nvm.page-cluster=0\n' > /etc/sysctl.d/99-o1s-perf.conf

systemctl daemon-reload
systemctl enable o1s-wireless-rebind.service gpu-profile.service zram-setup.service
systemctl restart o1s-wireless-rebind.service
systemctl restart NetworkManager || echo "install-provisioning: NetworkManager restart failed (usb0 recovery untouched; check journalctl -u NetworkManager)"

echo "installed: wireless rebind enabled, usb0 unmanaged, power-key suspend, GPU profiling + ZRAM configured"
echo "note: the logind drop-in applies on next logind restart or reboot"
