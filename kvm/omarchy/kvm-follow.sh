#!/bin/bash
# Moves the Dell U2723QE to bento-oma (HDMI) whenever the NuPhy keyboard connects to bento over Bluetooth.
# Pair: kvm/mac/kvm-follow.sh does the same for the Mac (USB-C). See kvm/README.md.
# Runs as the root system service kvm-follow.service, so it works before anyone logs in.

DEVICE=/org/bluez/hci0/dev_CC_C8_EA_1B_A0_AF   # NuPhy Air75 V2, Bluetooth channel 2 ("NuPhy Air75 V2-2")
MONITOR=CQ9YF34                                # DELL U2723QE serial number
INPUT=17                                       # HDMI

# BlueZ emits PropertiesChanged with Connected <true>/<false> on the device object; no polling needed.
gdbus monitor --system --dest org.bluez --object-path "$DEVICE" | while read -r line; do
  case "$line" in
    *"'Connected': <true>"*)
      if ddcutil --sn "$MONITOR" setvcp 60 "$INPUT" >/dev/null; then
        echo "keyboard connected, monitor -> HDMI"
      else
        echo "keyboard connected, monitor switch failed"
      fi
      ;;
    *"'Connected': <false>"*)
      echo "keyboard disconnected"
      ;;
  esac
done
