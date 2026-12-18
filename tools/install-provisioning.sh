#!/bin/bash
# install-provisioning.sh - converge a running o1s install with the subset
# of provisioning that needs no other files present:
#   * o1s-wireless-rebind.service (BCM4375 Wi-Fi/BT rebind after rootfs)
#   * NetworkManager unmanaged usb0 (USB recovery path stays ours)
#   * logind HandlePowerKey=suspend drop-in
# The GPU/cpufreq/audio/NFC units are written by rootfs/rootfs.sh.in on
# fresh installs; on existing installs they arrive with the next rootfs
# provisioning pass (their .ko/polld payloads are pushed by pushroot.sh).
# The unit text below is duplicated from rootfs/rootfs.sh.in - keep both
# in sync (same convention as tools/install-headless.sh).
#
# Run ON the device as root (or via sudo):  ./install-provisioning.sh
# Idempotent: re-running rewrites the same files and re-enables the unit.
set -eu

fail() { echo "install-provisioning: $*" >&2; exit 1; }
[ "$(id -u)" = 0 ] || fail "run as root (sudo $0)"

mkdir -p /etc/systemd/system/multi-user.target.wants \
         /etc/NetworkManager/conf.d \
         /etc/systemd/logind.conf.d

cat > /etc/systemd/system/o1s-wireless-rebind.service <<'WR'
[Unit]
Description=Rebind BCM4375 Wi-Fi/BT after rootfs mount (first probe ran pre-rootfs)
After=local-fs.target
ConditionPathExists=/sys/bus/pci/devices/0000:01:00.0

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/sh -c 'DEV=/sys/bus/pci/devices/0000:01:00.0; for i in $(seq 1 30); do [ -e "$DEV/driver" ] && break; sleep 1; done; if [ -e "$DEV/driver" ]; then DRV=$(basename "$(readlink "$DEV/driver")"); echo 0000:01:00.0 > "$DEV/driver/unbind" 2>/dev/null || true; sleep 1; echo 0000:01:00.0 > "/sys/bus/pci/drivers/$DRV/bind" 2>/dev/null || true; fi; for d in /sys/bus/platform/drivers/hci_uart/* /sys/bus/serial/drivers/hci_uart/*; do [ -e "$d/driver/unbind" ] || continue; n=$(basename "$d"); echo "$n" > "$d/driver/unbind" 2>/dev/null || true; sleep 1; echo "$n" > "$d/driver/bind" 2>/dev/null || true; done; true'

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

systemctl daemon-reload
systemctl enable o1s-wireless-rebind.service
systemctl restart o1s-wireless-rebind.service
systemctl restart NetworkManager || echo "install-provisioning: NetworkManager restart failed (usb0 recovery untouched; check journalctl -u NetworkManager)"

echo "installed: wireless rebind enabled, usb0 unmanaged, power-key suspend configured"
echo "note: the logind drop-in applies on next logind restart or reboot"
