#!/bin/bash
# install-headless.sh - install the headless-by-default display behavior on a
# running o1s install: no GDM and a dark internal panel until an external
# USB-C DP monitor (with EDID) is attached, then GNOME starts on it.
#
# Run ON the device as root (or via sudo):
#   ./install-headless.sh [user]     install (user defaults to the first UID>=1000)
#   ./install-headless.sh --remove   restore graphical boot and remove the watcher
set -eu

WATCHER=/usr/local/lib/o1s-headless-display
UNIT=/etc/systemd/system/o1s-headless-display.service
CONFIG=/etc/o1s-headless-display.conf
GDM_CONF=/etc/gdm/custom.conf

fail() { echo "install-headless: $*" >&2; exit 1; }
[ "$(id -u)" = 0 ] || fail "run as root (sudo $0)"

clear_autologin() {
  [ -f "$GDM_CONF" ] && sed -i '/^AutomaticLoginEnable=/d; /^AutomaticLogin=/d' "$GDM_CONF"
  return 0
}

if [ "${1:-}" = "--remove" ]; then
  systemctl disable --now o1s-headless-display.service 2>/dev/null || true
  rm -f "$UNIT" "$WATCHER" "$CONFIG"
  clear_autologin
  rm -f /etc/xdg/monitors.xml
  systemctl set-default graphical.target
  for v in /sys/class/vtconsole/vtcon*; do
    [ -w "$v/bind" ] && echo 1 > "$v/bind" 2>/dev/null || true
  done
  systemctl daemon-reload
  echo "removed; headless watcher disabled, graphical target restored (reboot to apply)"
  exit 0
fi

O1S_USER=${1:-}
if [ -z "$O1S_USER" ]; then
  O1S_USER=$(getent passwd | awk -F: '$3>=1000 && $3<60000 && $7 ~ /(bash|sh)$/ {print $1; exit}')
fi
[ -n "$O1S_USER" ] || fail "no desktop user found and none given (usage: $0 [user])"
getent passwd "$O1S_USER" >/dev/null || fail "user $O1S_USER does not exist"

mkdir -p "$(dirname "$WATCHER")"

cat > "$WATCHER" <<'WATCHER_EOF'
#!/bin/sh
# o1s-headless-display: keep the phone headless (SSH only, panel dark) and
# start GNOME on an external USB-C DP monitor when one with EDID attaches.
set -u
CONFIG=/etc/o1s-headless-display.conf
[ -f "$CONFIG" ] && . "$CONFIG"
O1S_USER=${O1S_USER:-}
O1S_POLL_SECONDS=${O1S_POLL_SECONDS:-2}
GDM_CONF=/etc/gdm/custom.conf

blank_internal_panel() {
  for b in /sys/class/backlight/*; do
    [ -w "$b/brightness" ] && echo 0 > "$b/brightness" 2>/dev/null
  done
  for v in /sys/class/vtconsole/vtcon*; do
    [ "$v" = /sys/class/vtconsole/vtcon0 ] && continue
    [ -w "$v/bind" ] && echo 0 > "$v/bind" 2>/dev/null
  done
}

conn_name() { n=${1##*/}; echo "${n#*-}"; }

find_dp() {
  # The DP connector reports "connected" even without a sink; a real monitor
  # is only certain when the driver has read a non-empty EDID.
  for c in /sys/class/drm/card*-DP-*; do
    [ -e "$c/edid" ] || continue
    sz=$(wc -c < "$c/edid" 2>/dev/null || echo 0)
    if [ "$sz" -eq 0 ] && [ -w "$c/status" ]; then
      echo detect > "$c/status" 2>/dev/null || true
      sz=$(wc -c < "$c/edid" 2>/dev/null || echo 0)
    fi
    if [ "$sz" -gt 0 ]; then
      DP_PATH=$c
      DP_NAME=$(conn_name "$c")
      return 0
    fi
  done
  return 1
}

internal_connectors() {
  for c in /sys/class/drm/card*-DSI-* /sys/class/drm/card*-eDP-* /sys/class/drm/card*-LVDS-*; do
    [ -e "$c/status" ] && conn_name "$c"
  done
}

set_autologin() {
  [ -n "$O1S_USER" ] || return 0
  touch "$GDM_CONF"
  sed -i '/^AutomaticLoginEnable=/d; /^AutomaticLogin=/d' "$GDM_CONF"
  if grep -q '^\[daemon\]' "$GDM_CONF"; then
    sed -i "/^\[daemon\]/a AutomaticLoginEnable=true\nAutomaticLogin=$O1S_USER" "$GDM_CONF"
  else
    { echo '[daemon]'; echo 'AutomaticLoginEnable=true'
      echo "AutomaticLogin=$O1S_USER"; cat "$GDM_CONF"; } > "$GDM_CONF.tmp" \
      && mv "$GDM_CONF.tmp" "$GDM_CONF"
  fi
}

clear_autologin() {
  [ -f "$GDM_CONF" ] && sed -i '/^AutomaticLoginEnable=/d; /^AutomaticLogin=/d' "$GDM_CONF"
  return 0
}

generate_monitors_xml() {
  python3 - "$DP_PATH/edid" "$DP_NAME" "$(internal_connectors)" <<'PYEOF'
import os, struct, sys
from xml.sax.saxutils import escape

edid_path, dp_name, internal = sys.argv[1], sys.argv[2], sys.argv[3].split()
out_path = os.environ.get("O1S_MONITORS_OUT", "/etc/xdg/monitors.xml")
data = open(edid_path, "rb").read()
if len(data) < 128:
    sys.exit("EDID too short")

mid = struct.unpack(">H", data[8:10])[0]
vendor = "".join(chr(((mid >> s) & 31) + 64) for s in (10, 5, 0))
prod_code = struct.unpack("<H", data[10:12])[0]
serial_num = struct.unpack(">I", data[12:16])[0]
product = "0x%04x" % prod_code
serial = "0x%08x" % serial_num
mode = None
for off in (54, 72, 90, 108):
    d = data[off:off + 18]
    if len(d) < 18:
        continue
    if d[0] == 0 and d[1] == 0 and d[2] == 0:
        tag = d[3]
        text = d[5:18].split(b"\x00")[0].split(b"\n")[0].decode("ascii", "ignore").strip()
        if tag == 0xFC and text:
            product = text
        elif tag == 0xFF and text:
            serial = text
        continue
    if mode is None:
        pclk = struct.unpack("<H", d[0:2])[0] * 10000
        if pclk:
            hact = d[2] | ((d[4] & 0xF0) << 4)
            hblank = d[3] | ((d[4] & 0x0F) << 8)
            vact = d[5] | ((d[7] & 0xF0) << 4)
            vblank = d[6] | ((d[7] & 0x0F) << 8)
            rate = pclk / float((hact + hblank) * (vact + vblank))
            mode = (hact, vact, rate)

spec = ("<monitorspec><connector>%s</connector><vendor>%s</vendor>"
        "<product>%s</product><serial>%s</serial></monitorspec>"
        % (escape(dp_name), escape(vendor), escape(product), escape(serial)))
mode_xml = ""
if mode:
    mode_xml = ("<mode><width>%d</width><height>%d</height><rate>%r</rate></mode>"
                % mode)
disabled = "".join(
    "<disabled><monitorspec><connector>%s</connector><vendor>unknown</vendor>"
    "<product>unknown</product><serial>unknown</serial></monitorspec></disabled>"
    % escape(name) for name in internal)
xml = ('<monitors version="2">\n  <configuration>\n'
       '    <layoutmode>logical</layoutmode>\n'
       '    <logicalmonitor>\n      <x>0</x>\n      <y>0</y>\n'
       '      <scale>1</scale>\n      <primary>yes</primary>\n'
       "      <monitor>%s%s</monitor>\n    </logicalmonitor>\n    %s\n"
       "  </configuration>\n</monitors>\n" % (spec, mode_xml, disabled))
os.makedirs(os.path.dirname(out_path), exist_ok=True)
open(out_path, "w").write(xml)
PYEOF
}

prepare_display_config() {
  mkdir -p /etc/xdg
  user_home=""
  [ -n "$O1S_USER" ] && user_home=$(getent passwd "$O1S_USER" 2>/dev/null | cut -d: -f6)
  if [ -n "$user_home" ] && [ -f "$user_home/.config/monitors.xml" ] \
     && grep -q "<connector>$DP_NAME</connector>" "$user_home/.config/monitors.xml"; then
    cp "$user_home/.config/monitors.xml" /etc/xdg/monitors.xml && return 0
  fi
  generate_monitors_xml 2>/dev/null || true
}

blank_internal_panel
connected=0
retry=0
while true; do
  if find_dp; then
    if systemctl is-active --quiet gdm; then
      connected=1
      retry=0
    else
      retry=$((retry + 1))
      if [ "$connected" = 0 ] || [ "$retry" -ge 60 ]; then
        prepare_display_config
        set_autologin
        blank_internal_panel
        systemctl start --no-block gdm || true
        connected=1
        retry=0
        ( sleep 2; blank_internal_panel; sleep 3; blank_internal_panel
          sleep 5; blank_internal_panel; sleep 10; blank_internal_panel ) &
      fi
    fi
  else
    connected=0
    retry=0
    if systemctl is-active --quiet gdm; then
      systemctl stop --no-block gdm || true
      clear_autologin
    fi
    blank_internal_panel
  fi
  sleep "$O1S_POLL_SECONDS"
done
WATCHER_EOF
chmod 755 "$WATCHER"

cat > "$CONFIG" <<EOF
# o1s-headless-display configuration (managed by tools/install-headless.sh)
O1S_USER=$O1S_USER
O1S_POLL_SECONDS=2
EOF

cat > "$UNIT" <<'UNIT_EOF'
[Unit]
Description=Start GNOME only when an external DP monitor is connected
After=systemd-udev-settle.service
Wants=systemd-udev-settle.service

[Service]
Type=simple
ExecStart=/usr/local/lib/o1s-headless-display
Restart=always
RestartSec=2

[Install]
WantedBy=multi-user.target
UNIT_EOF

systemctl daemon-reload
systemctl enable o1s-headless-display.service
systemctl set-default multi-user.target
systemctl restart o1s-headless-display.service

echo "installed: headless by default for user $O1S_USER"
echo "note: without an external monitor the watcher stops gdm (local GNOME session will end); SSH is unaffected"
