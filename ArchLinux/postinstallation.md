---
title: Arch Linux - Post-Installation
---

# Arch Linux - Post-Installation

Personal [Arch Linux](https://www.archlinux.org) post-installation guide; this is part of
[my Linux installation guides](../index.md).

**WARNING**: Pay special attention when installing packages from the
[AUR](https://aur.archlinux.org/). Carefully check the
[PKGBUILD](https://wiki.archlinux.org/title/PKGBUILD), any *.install* files and any other files in
the package for malicious or dangerous commands.

## Overview

This guide sets up the following components:

- Privilege elevation: [sudo](https://www.sudo.ws)
- Firewall: [firewalld](https://firewalld.org)
- Time synchronization: [chrony](https://chrony-project.org)
- Power management: [TLP](https://linrunner.de/tlp)
- Sound server: [PipeWire](https://pipewire.org)
- Bluetooth: [BlueZ](https://www.bluez.org)
- Printing: [CUPS](https://openprinting.github.io/cups/)

## Privilege Elevation

### sudo

As the `root` user

```
pacman -S sudo
```

then open `/etc/sudoers` using `visudo`

```
EDITOR=vim visudo
```

and uncomment the line `%wheel ALL=(ALL:ALL) ALL` to allow members of the `wheel` group to run
commands as other users.

## Create Unprivileged User

As the `root` user, create an unprivileged user `<user>`

```
useradd -U -u <uid> -m -k /dev/null <user>
passwd <user>
```

where `<uid>` is the user ID. Add `<user>` to the `wheel` group

```
usermod -aG wheel <user>
```

It will be assumed that the rest of this guide is done by an unprivileged user.

## Solid State Drive

If the system is installed on an SSD, check that it supports TRIM

```
lsblk --discard
```

Non-zero values in the `DISC-GRAN` and `DISC-MAX` columns mean that the device supports TRIM. If it
does, allow discards and disable the dm-crypt workqueues on the encrypted partitions, setting those
options as default in the LUKS2 header with `--persistent` (see
[dm-crypt/Specialties](https://wiki.archlinux.org/title/Dm-crypt/Specialties))

```
sudo cryptsetup --allow-discards --perf-no_read_workqueue --perf-no_write_workqueue \
    --persistent refresh cryptroot
sudo cryptsetup --allow-discards --perf-no_read_workqueue --perf-no_write_workqueue \
    --persistent refresh crypthome
```

To check them, run `sudo cryptsetup luksDump /dev/<devpart_root>` and
`sudo cryptsetup luksDump /dev/<devpart_home>` and look for the `Flags` line, where
`<devpart_root>` and `<devpart_home>` are the root and home partitions (see the
[installation guide](installation.md#partition-the-disks)). Then, enable
[periodic TRIM](https://wiki.archlinux.org/title/Solid_state_drive#Periodic_TRIM)

```
sudo systemctl enable --now fstrim.timer
```

## Firewall

### firewalld

```
sudo pacman -S firewalld
sudo systemctl enable --now firewalld.service
```

## General Packages

```
sudo pacman -S base-devel man-db man-pages openssh tmux rsync git wget unzip p7zip bc htop tree
```

## Kernel Parameters

Add the following kernel parameters:

- `rw`: the root device is mounted read-write instead of read-only (see this
  [forum post](https://bbs.archlinux.org/viewtopic.php?pid=1303683#p1303683)).
- `quiet loglevel=3 udev.log_level=3`: silent boot.

With rEFInd, the kernel parameters are specified with the `options` keyword of the
[boot stanza](https://www.rodsbooks.com/refind/configfile.html#stanzas). This is done in the
section below.

## Boot Loader

### rEFInd

Add the [kernel parameters](#kernel-parameters) in `<rEFInd_dir>/refind.conf`, where
`<rEFInd_dir>` is the directory of the ESP where rEFInd is installed (see the
[installation guide](installation.md#boot-loader---refind))

{: data-file="<rEFInd_dir>/refind.conf"}
```
...
menuentry "Arch Linux" {
    volume    "<PARTUUID_ESP>"
    loader    /EFI/archlinux/vmlinuz-linux
    initrd    /EFI/archlinux/initramfs-linux.img
    options   "cryptdevice=UUID=<UUID_root>:cryptroot root=/dev/mapper/cryptroot rw quiet loglevel=3 udev.log_level=3"
}
```

#### Configuration and Theme

Get the files for the custom theme

```
git clone https://github.com/bobafetthotmail/refind-theme-regular.git
git clone https://github.com/htower/refind-theme-regular-black.git
sudo mkdir -p <rEFInd_dir>/theme/icons
sudo cp refind-theme-regular/icons/256-96/* <rEFInd_dir>/theme/icons
sudo cp refind-theme-regular-black/icons/256-96/bg.png <rEFInd_dir>/theme/icons/bg_black.png
sudo cp refind-theme-regular-black/icons/256-96/selection-big.png <rEFInd_dir>/theme/icons/selection_black-big.png
sudo cp refind-theme-regular-black/icons/256-96/selection-small.png <rEFInd_dir>/theme/icons/selection_black-small.png
```

Create `<rEFInd_dir>/myconf.conf` with the following content

{: data-file="<rEFInd_dir>/myconf.conf"}
```
# Configuration
timeout 20
use_nvram false
hideui label,singleuser,hints
use_graphics_for linux,osx,windows
showtools shell,gdisk,memtest,mok_tool,apple_recovery,windows_recovery,about,hidden_tags,firmware,reboot,exit
scanfor manual,external

# Theme
icons_dir theme/icons
big_icon_size 128
small_icon_size 48
banner theme/icons/bg_black.png
selection_big theme/icons/selection_black-big.png
selection_small theme/icons/selection_black-small.png
```

Comment out the configuration values in `<rEFInd_dir>/refind.conf` (except the boot stanza) and
include the file `myconf.conf`

{: data-file="<rEFInd_dir>/refind.conf"}
```
...
include myconf.conf
...
```

## NTP

### chrony

```
sudo pacman -S chrony
```

Apply the following configuration in `/etc/chrony.conf`

{: data-file="/etc/chrony.conf"}
```
...
pool 2.pool.ntp.org iburst maxsources 4
...
```

`systemd-timesyncd.service` is in conflict with `chronyd.service`, so disable it first and then
enable `chronyd.service`

```
sudo systemctl disable --now systemd-timesyncd.service
sudo systemctl enable --now chronyd.service
```

Install the dispatcher script

```
sudo cp /usr/share/doc/chrony/examples/chrony.nm-dispatcher.onoffline /etc/NetworkManager/dispatcher.d/20-chrony-onoffline.sh
sudo chmod 700 /etc/NetworkManager/dispatcher.d/20-chrony-onoffline.sh
```

## Power Management

### TLP

If the system is a laptop, install and enable TLP

```
sudo pacman -S ethtool smartmontools tlp tlp-rdw
sudo systemctl enable tlp.service
```

Mask systemd services to avoid conflicts with TLP's radio device switching options

```
sudo systemctl mask systemd-rfkill.service
sudo systemctl mask systemd-rfkill.socket
```

Configure TLP via `/etc/tlp.d/01-myconf.conf`

{: data-file="/etc/tlp.d/01-myconf.conf"}
```
TLP_PROFILE_DEFAULT=PRF
DISK_DEVICES="<dev1> ... <devn>"
DEVICES_TO_DISABLE_ON_STARTUP="bluetooth"
USB_EXCLUDE_PHONE=1
START_CHARGE_THRESH_BAT0=75
STOP_CHARGE_THRESH_BAT0=85
```

## Sound

### PipeWire

```
sudo pacman -S pipewire wireplumber pipewire-alsa pipewire-pulse pipewire-jack
```

## Bluetooth

```
sudo pacman -S bluez bluez-utils
sudo systemctl enable --now bluetooth.service
```

## Backlight Control

### brightnessctl

```
sudo pacman -S brightnessctl
```

## Printing

```
sudo pacman -S cups cups-pdf
sudo systemctl enable --now cups.socket
```

## Graphical Environment

Set up the graphical environment following the
[graphical environment guide](graphical-environment.md).
