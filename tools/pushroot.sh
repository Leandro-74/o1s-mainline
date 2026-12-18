#!/bin/bash
# Waits for the phone's USB NIC (VID 0525), sets 10.21.0.1/24, streams the Arch tarball to tcp/2324 (retrying only while the
# phone is not listening yet - never probes the port, because the receiver is a one-shot nc), then waits for sshd.
TAR=${TAR:-/home/tom/Downloads/ArchLinuxARM-aarch64-latest.tar.gz}
[ -f "$TAR" ] || { echo "[push] missing $TAR"; exit 1; }
IF=""
for i in $(seq 1 240); do
  for d in /sys/class/net/*; do
    n=$(basename "$d"); [ -e "$d/device" ] || continue
    udevadm info -q property -p "$d" 2>/dev/null | grep -q '^ID_VENDOR_ID=0525' && IF=$n && break 2
  done
  sleep 1
done
[ -n "$IF" ] || { echo "[push] no 0525 net interface appeared"; exit 1; }
echo "[push] iface $IF"
command -v nmcli >/dev/null && sudo nmcli device set "$IF" managed no 2>/dev/null
sudo ip addr flush dev "$IF"; sudo ip addr add 10.21.0.1/24 dev "$IF"; sudo ip link set "$IF" up
for i in $(seq 1 60); do ping -c1 -W1 10.21.0.2 >/dev/null 2>&1 && break; done
echo "[push] phone answers ping; streaming $(du -h "$TAR" | cut -f1) to 10.21.0.2:2324"
while :; do
  bash -c 'exec 3<>/dev/tcp/10.21.0.2/2324 || exit 99; cat "$1" >&3' _ "$TAR" 2>/dev/null
  rc=$?; [ $rc -ne 99 ] && break; sleep 1
done
echo "[push] stream finished (rc=$rc); phone is extracting, then switch_root"
for i in $(seq 1 300); do
  (exec 3<>/dev/tcp/10.21.0.2/22) 2>/dev/null && { echo "[push] sshd is up:  ssh root@10.21.0.2   (try root/root or alarm/alarm)"; break; }
  sleep 1
done
if ! (exec 3<>/dev/tcp/10.21.0.2/22) 2>/dev/null; then
  echo "[push] ssh did not come up in 5 min; check serial and: exec 3<>/dev/tcp/10.21.0.2/2323; echo 'c /rootfs.log' >&3; timeout 3 cat <&3"
  exit 1
fi
# Push built kernel modules to /usr/local/lib. A fresh rootfs has password
# auth only (no authorized_keys is provisioned), so BatchMode/key-only SSH
# cannot work there: authenticate interactively (the device root password),
# or non-interactively by exporting SSHPASS and having sshpass installed
# (sshpass -e reads it from the environment; no credential is stored in
# this script). Run from the repo root so that artifacts/*.ko are the
# modules produced by the last tools/build.sh run.
SSH_OPTS=(-o StrictHostKeyChecking=accept-new)
if [ -n "${SSHPASS:-}" ] && command -v sshpass >/dev/null; then
  PUSH_SSH=(sshpass -e ssh "${SSH_OPTS[@]}")
  PUSH_SCP=(sshpass -e scp "${SSH_OPTS[@]}")
else
  PUSH_SSH=(ssh "${SSH_OPTS[@]}")
  PUSH_SCP=(scp "${SSH_OPTS[@]}")
fi
shopt -s nullglob
MODS=(artifacts/*.ko)
if [ ${#MODS[@]} -gt 0 ]; then
  echo "[push] installing modules: ${MODS[*]}"
  "${PUSH_SSH[@]}" root@10.21.0.2 'mkdir -p /usr/local/lib' &&
    "${PUSH_SCP[@]}" "${MODS[@]}" root@10.21.0.2:/usr/local/lib/ &&
    "${PUSH_SSH[@]}" root@10.21.0.2 'systemctl restart o1s-gpu-devfreq.service t2s-cpufreq.service t2s-audio.service 2>/dev/null; true' ||
    echo "[push] WARNING: module push failed; install manually with scp to /usr/local/lib/"
else
  echo "[push] no artifacts/*.ko found; skipping module push"
fi
if [ -f tools/nfc-polld.py ]; then
  echo "[push] installing NFC poll daemon"
  "${PUSH_SCP[@]}" tools/nfc-polld.py root@10.21.0.2:/usr/local/bin/t2s-nfc-poll.py &&
    "${PUSH_SSH[@]}" root@10.21.0.2 'chmod +x /usr/local/bin/t2s-nfc-poll.py; systemctl restart t2s-nfc.service 2>/dev/null; true' ||
    echo "[push] WARNING: nfc-polld install failed; copy tools/nfc-polld.py to /usr/local/bin/t2s-nfc-poll.py manually"
fi
exit 0
