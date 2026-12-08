#!/bin/bash
# Moves the Dell U2723QE to bento-oma (HDMI) whenever the NuPhy keyboard connects to bento over Bluetooth.
# Pair: kvm/mac/kvm-follow.sh does the same for the Mac (USB-C). See kvm/README.md.
# Runs as the root system service kvm-follow.service, so it works before anyone logs in.
#
# It also runs Hex (dictation) only while the keyboard is here: the mic is on the Dell's USB hub, which goes with
# the monitor, and without it Hex retries the mic thousands of times an hour and floods the system log.

DEVICE=/org/bluez/hci0/dev_CC_C8_EA_1B_A0_AF   # NuPhy Air75 V2, Bluetooth channel 2 ("NuPhy Air75 V2-2")
MONITOR=CQ9YF34                                # DELL U2723QE serial number
INPUT=17                                       # HDMI
DESK_USER=jp                                   # whose Hex user service to start and stop

# Start or stop Hex in the desk user's session. Quietly does nothing when that user's service manager isn't up.
hex() {
  if systemctl --user -M "$DESK_USER@" "$1" hex.service >/dev/null 2>&1; then
    echo "hex: $1"
  fi
}

# The keyboard's state when this starts (a restart, or boot), since the monitor below only reports changes.
if busctl get-property org.bluez "$DEVICE" org.bluez.Device1 Connected 2>/dev/null | grep -q true; then
  hex start
else
  hex stop
fi

# BlueZ emits PropertiesChanged with Connected <true>/<false> on the device object; no polling needed.
gdbus monitor --system --dest org.bluez --object-path "$DEVICE" | while read -r line; do
  case "$line" in
    *"'Connected': <true>"*)
      if ddcutil --sn "$MONITOR" setvcp 60 "$INPUT" >/dev/null; then
        echo "keyboard connected, monitor -> HDMI"
      else
        echo "keyboard connected, monitor switch failed"
      fi
      hex start
      ;;
    *"'Connected': <false>"*)
      echo "keyboard disconnected"
      hex stop
      ;;
  esac
done
