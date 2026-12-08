# kvm

Software KVM for the Mac and bento sharing one Dell U2723QE. The keyboard picks the computer, and the monitor
follows it.

- NuPhy Air75 V2: `Fn + 1` = Mac (Bluetooth channel 1), `Fn + 2` = bento-oma (Bluetooth channel 2, paired with
  Omarchy; Windows would need it paired again)
- Whichever computer the keyboard connects to switches the monitor input to itself over DDC/CI
- Dell U2723QE inputs: USB-C (Mac) = 27, DisplayPort = 15, HDMI (bento) = 17

The two sides are independent and never talk to each other.

## Mac

`mac/kvm-follow.sh`, run by the launchd agent `mac/dev.juan.kvm-follow.plist`. It polls the IORegistry for the
keyboard's BLE HID device (`blueutil --is-connected` misreports BLE keyboards) and runs `m1ddc` on connect.

```sh
brew install m1ddc
cp ~/dotfiles/kvm/mac/dev.juan.kvm-follow.plist ~/Library/LaunchAgents/
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/dev.juan.kvm-follow.plist
```

Log: `~/Library/Logs/kvm-follow.log`. Restart after editing: `launchctl kickstart -k gui/$(id -u)/dev.juan.kvm-follow`

## Omarchy (bento-oma)

`omarchy/kvm-follow.sh`, installed as `/usr/local/bin/kvm-follow` and run by the root system service
`omarchy/kvm-follow.service`. It listens to BlueZ over D-Bus (`gdbus monitor`) for the keyboard's `Connected`
property, so it doesn't poll, and runs `ddcutil` on connect. As a system service it works before anyone logs in.
It also starts Hex (the dictation user service) when the keyboard connects and stops it when it leaves: the mic is
on the Dell's USB hub, which follows the monitor, and without it Hex floods the system log retrying the mic.

Channel 2 is paired with Omarchy (2026-12-04; pairing mode gave it the address `CC:C8:EA:1B:A0:AF`, which is
hardcoded in the script). Copying the Windows LE key over didn't work, so Windows needs channel 2 paired again
before Fn+2 works there, and that in turn breaks it for Omarchy. If the address changes after a re-pair, update
`DEVICE` in the script.

```sh
scp ~/dotfiles/kvm/omarchy/kvm-follow.{sh,service} bento-oma:/tmp/
ssh bento-oma 'sudo install -m 755 /tmp/kvm-follow.sh /usr/local/bin/kvm-follow &&
  sudo install -m 644 /tmp/kvm-follow.service /etc/systemd/system/ &&
  sudo systemctl daemon-reload && sudo systemctl enable --now kvm-follow && sudo systemctl restart kvm-follow'
```

Log: `journalctl -u kvm-follow`.

## Windows

`windows/kvm-follow.ps1`, installed at `%USERPROFILE%\kvm\kvm-follow.ps1` and run by the scheduled task `kvm-follow`
(at logon, in the user's session, headless). It polls the Bluetooth device's `IsConnected` property and sets the
input through `dxva2.dll`, so nothing extra needs installing. DDC only works from the interactive session, not from
SSH or a service.

Update over SSH:

```sh
scp ~/dotfiles/kvm/windows/kvm-follow.ps1 jp@192.168.68.52:kvm/kvm-follow.ps1
ssh jp@192.168.68.52 'schtasks /End /TN kvm-follow & schtasks /Run /TN kvm-follow'
```

Log: `%LOCALAPPDATA%\kvm-follow.log`. Windows needs sleep disabled on AC power, or the watcher stops with the PC.

After a Windows reboot nobody is logged in, so this task isn't running and Fn+2 won't switch the monitor. Switch it
with the Raycast "Switch Monitor to Windows" command and log in. See `../bento/README.md`.
