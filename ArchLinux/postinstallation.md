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
- Time synchronisation: [chrony](https://chrony-project.org)
- Power management: [TLP](https://linrunner.de/tlp)
- Sound server: [PipeWire](https://pipewire.org)
- Bluetooth: [BlueZ](https://bluez.github.io)
- Printing: [CUPS](https://openprinting.github.io/cups/)
- Backlight: [brightnessctl](https://github.com/Hummer12007/brightnessctl)

## Unlock the Home Partition with a Key File

As the `root` user, create a key file for unlocking the home partition, or use an existing one, and
set the correct permissions. The key file is stored in `/etc/cryptsetup-keys.d/` and named
`crypthome.key` after the mapped device of the home partition, so that systemd finds it
automatically at boot instead of asking for the passphrase (see
[crypttab(5)](https://www.freedesktop.org/software/systemd/man/latest/crypttab.html)). First,
create the directory

```
mkdir -m 700 /etc/cryptsetup-keys.d
```

- If creating a file, execute

  ```
  (umask 077; dd bs=512 count=4 if=/dev/random of=/etc/cryptsetup-keys.d/crypthome.key iflag=fullblock)
  chmod 600 /etc/cryptsetup-keys.d/crypthome.key
  ```

- If copying a file, execute

  ```
  (umask 077; cp <path_to_file> /etc/cryptsetup-keys.d/crypthome.key)
  chmod 600 /etc/cryptsetup-keys.d/crypthome.key
  ```

`umask 077` makes the file readable only by `root` from the moment it is created.

Add a keyslot for the key file to the LUKS header

```
cryptsetup luksAddKey /dev/<devpart_home> /etc/cryptsetup-keys.d/crypthome.key
```

where `<devpart_home>` is the home partition (see the
[installation guide](installation.md#partition-the-disks)).

## Privilege Elevation - sudo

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

## Firewall - firewalld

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

## Boot Loader - rEFInd

Add the [kernel parameters](#kernel-parameters) in `/esp/<rEFInd_dir>/refind.conf`, where
`<rEFInd_dir>` is the directory in the ESP where rEFInd is installed (see the
[installation guide](installation.md#boot-loader---refind))

{: data-file="/esp/<rEFInd_dir>/refind.conf"}
```
...
menuentry "Arch Linux" {
    volume    "<PARTUUID_ESP>"
    icon      /<rEFInd_dir>/icons/os_arch.png
    loader    /EFI/archlinux/vmlinuz-linux
    initrd    /EFI/archlinux/initramfs-linux.img
    options   "cryptdevice=UUID=<UUID_root>:cryptroot root=/dev/mapper/cryptroot rw quiet loglevel=3 udev.log_level=3"
}
```

### Theme

Get the files for the custom theme

```
git clone https://github.com/bobafetthotmail/refind-theme-regular.git
git clone https://github.com/htower/refind-theme-regular-black.git
sudo mkdir -p /esp/<rEFInd_dir>/theme/icons
sudo cp refind-theme-regular/icons/256-96/* /esp/<rEFInd_dir>/theme/icons
sudo cp refind-theme-regular-black/icons/256-96/bg.png /esp/<rEFInd_dir>/theme/icons/bg_black.png
sudo cp refind-theme-regular-black/icons/256-96/selection-big.png /esp/<rEFInd_dir>/theme/icons/selection_black-big.png
sudo cp refind-theme-regular-black/icons/256-96/selection-small.png /esp/<rEFInd_dir>/theme/icons/selection_black-small.png
```

Add the theme options to `/esp/<rEFInd_dir>/refind.conf`, before the boot stanza, and update the
stanza's icon path

{: data-file="/esp/<rEFInd_dir>/refind.conf"}
```
...
icons_dir theme/icons
big_icon_size 128
small_icon_size 48
banner theme/icons/bg_black.png
selection_big theme/icons/selection_black-big.png
selection_small theme/icons/selection_black-small.png

menuentry "Arch Linux" {
    volume    "<PARTUUID_ESP>"
    icon      /<rEFInd_dir>/theme/icons/os_arch.png
...
```

## Time Synchronisation - chrony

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

## Power Management - TLP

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

## Sound Server - PipeWire

```
sudo pacman -S pipewire wireplumber pipewire-alsa pipewire-pulse pipewire-jack
```

## Bluetooth - BlueZ

```
sudo pacman -S bluez bluez-utils
sudo systemctl enable --now bluetooth.service
```

## Printing - CUPS

```
sudo pacman -S cups cups-pdf
sudo systemctl enable --now cups.socket
```

## Backlight - brightnessctl

```
sudo pacman -S brightnessctl
```

## Graphical Environment

Set up the graphical environment following the
[graphical environment guide](graphical-environment.md).
