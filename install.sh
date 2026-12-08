#!/bin/sh
# Usage: sudo ./install.sh AA:BB:CC:DD:EE:FF   (the headset's Bluetooth MAC, from `bluetoothctl devices`)
set -e
[ -n "$1" ] || { echo "usage: sudo $0 <headset-bluetooth-mac>" >&2; exit 1; }
cd "$(dirname "$0")"
install -m 755 bt-dongle-guard /usr/local/bin/bt-dongle-guard
install -m 644 90-bt-dongle-guard.rules /etc/udev/rules.d/90-bt-dongle-guard.rules
echo "HEADSET_MAC=$1" > /etc/default/bt-dongle-guard
udevadm control --reload
if lsusb -d 6993:b204 >/dev/null 2>&1; then /usr/local/bin/bt-dongle-guard add; fi
echo "installed; check with: journalctl -t bt-dongle-guard"
