# Yealink BH70 + BT51 dongle: stop the headset also connecting over the laptop's Bluetooth

A Linux fix for a Bluetooth headset that connects twice: once through its own USB dongle and once
directly to the computer's built-in Bluetooth. A udev rule blocks the direct link while the dongle is
plugged in and lifts the block when the dongle is removed.

Tested on 2026-12-08 with Ubuntu (kernel 7.0, PipeWire, BlueZ), a **Yealink BH70** headset and its **Yealink BT51**
USB dongle (USB ID `6993:b204`).

## The problem

The BH70 was paired with the BT51 dongle **and** with the laptop's Bluetooth adapter. Both links came up, so
PipeWire offered two devices for the same headset:

| Device | PipeWire node | Audio |
|---|---|---|
| Through the BT51 dongle (USB audio) | `alsa_output.usb-Yealink_Yealink_BT51_...analog-stereo` | 48 kHz stereo out; the dongle handles the Bluetooth codec |
| Direct to the laptop (BlueZ, HFP) | `bluez_output.<MAC>.1` / `bluez_input.<MAC>.0` | 16 kHz mono (HFP) |

The direct link sounds worse and competes with the dongle for the headset, so apps could end up on the bad one.

## The fix

- `90-bt-dongle-guard.rules`: when the dongle (`6993:b204`) is plugged in, runs `bt-dongle-guard add`; when it
  is removed, runs `bt-dongle-guard remove`. It uses `systemd-run --no-block` so udev doesn't wait on
  `bluetoothctl`.
- `bt-dongle-guard`: `add` runs `bluetoothctl disconnect` and then `bluetoothctl block` on the headset's MAC;
  `remove` runs `bluetoothctl unblock`. It logs to the journal with the tag `bt-dongle-guard`.
- `/etc/default/bt-dongle-guard`: holds `HEADSET_MAC=...`, so no device address is in the code.

`block` is used rather than only `disconnect`, because the headset reconnects on its own right after a
plain disconnect. Without the dongle, the headset still pairs directly as usual.

## Install

```bash
bluetoothctl devices              # find the headset's MAC
sudo ./install.sh AA:BB:CC:DD:EE:FF
```

If the dongle is already plugged in, `install.sh` applies the block immediately.

## Verify

```bash
bluetoothctl info AA:BB:CC:DD:EE:FF | grep -E 'Blocked|Connected'   # with dongle: Blocked: yes, Connected: no
pactl list short sinks | grep -E 'bluez|BT51'                     # only the BT51 sink should be listed
journalctl -t bt-dongle-guard
```

Confirmed on 2026-12-08: the block applied at install, and unplugging and replugging the dongle triggered it again
(`dongle add: ... blocked`). The `remove` path (unblock on unplug) is in the rule but wasn't confirmed separately.

## Other dongles and headsets

To use this with a different headset and dongle pair, change the vendor and product IDs in
`90-bt-dongle-guard.rules` and in the `lsusb -d` check in `install.sh`.

## Uninstall

```bash
sudo rm /etc/udev/rules.d/90-bt-dongle-guard.rules /usr/local/bin/bt-dongle-guard /etc/default/bt-dongle-guard
sudo udevadm control --reload
bluetoothctl unblock AA:BB:CC:DD:EE:FF
```

## License

MIT
