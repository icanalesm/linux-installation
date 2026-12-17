---
title: Arch Linux - Post-Installation
---

# Arch Linux - Post-Installation

Personal [Arch Linux](https://www.archlinux.org) post-installation guide; this is part of
[my Linux installation guides](../index.md).

**WARNING**: Put special attention when installing packages from the
[AUR](https://aur.archlinux.org/). Carefully check the
[PKGBUILD](https://wiki.archlinux.org/title/PKGBUILD), any *.install* files and any other files in
the package for malicious or dangerous commands.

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

As the `root` user, create a non-privileged user `<user>`

```
useradd -U -u <uid> -m -k /dev/null <user>
passwd <user>
```

where `<uid>` is the user ID. Add `<user>` to the `wheel` group

```
usermod -aG wheel <user>
```

It will be assumed that the rest of this guide is done using an unprivileged user.

## General Packages

```
sudo pacman -S base-devel man-db man-pages openssh tmux rsync git wget unzip p7zip bc htop tree
```

## Kernel Parameters

- `rw`: the root device is mounted read-write instead of read-only (see this
  [forum post](https://bbs.archlinux.org/viewtopic.php?pid=1303683#p1303683)).
- `quiet loglevel=3 udev.log_priority=3`: silent boot.

Add the parameters above to the `options` of the
[boot stanza](https://www.rodsbooks.com/refind/configfile.html#stanzas) in
`<rEFInd_dir>/refind.conf`, where `<rEFInd_dir>` is the directory of the ESP where rEFInd is
installed (see the [installation guide](installation.md#boot-loader---refind)).

{: data-file="<rEFInd_dir>/refind.conf"}
```
...
menuentry "Arch Linux" {
    volume    "<PARTUUID_ESP>"
    loader    /EFI/archlinux/vmlinuz-linux
    initrd    /EFI/archlinux/initramfs-linux.img
    options   "cryptdevice=UUID=<UUID_root>:cryptroot root=/dev/mapper/cryptroot rw quiet loglevel=3 udev.log_priority=3"
}
```

## Boot Loader

### rEFInd

Get rEFInd themes and copy the relevant files to the ESP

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
timeout 20
use_nvram false
hideui label,singleuser,hints
use_graphics_for linux,osx,windows
showtools shell,gdisk,memtest,mok_tool,apple_recovery,windows_recovery,about,hidden_tags,firmware,reboot,exit
scanfor manual,external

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

## Firewall

### firewalld

```
sudo pacman -S firewalld
sudo systemctl enable --now firewalld.service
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
sudo systemctl disable systemd-timesyncd.service
sudo systemctl enable chronyd.service
```

Install the dispatcher script

```
sudo cp /usr/share/doc/chrony/examples/chrony.nm-dispatcher.onoffline /etc/NetworkManager/dispatcher.d/20-chrony-onoffline.sh
sudo chmod 700 /etc/NetworkManager/dispatcher.d/20-chrony-onoffline.sh
```

## Power Management

### TLP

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
sudo pacman -S pipewire wireplumber pipewire-alsa pipewire-pulse pipewire-jack pavucontrol
```

## Bluetooth

```
sudo pacman -S bluez bluez-utils
```

## Backlight Control

### brightnessctl

```
sudo pacman -S brightnessctl
```

## Fonts

```
sudo pacman -S ttf-ibm-plex otf-font-awesome
```

## Printing

```
sudo pacman -S cups cups-pdf
sudo systemctl enable --now cups.socket
```

## X Window System

```
sudo pacman -S xorg-server xorg-xinit xorg-xrandr
```

### Keyboard and Touchpad Configuration

#### Touchpad - Tap-to-Click and Correct Scrolling

Add `Option "Tapping" "On"` and `Option "NaturalScrolling" "Off"` to the *touchpad* section in
`/etc/X11/xorg.conf.d/40-libinput.conf`

{: data-file="/etc/X11/xorg.conf.d/40-libinput.conf"}
```
Section "InputClass"
	Identifier "libinput touchpad catchall"
	MatchIsTouchpad "on"
	MatchDevicePath "/dev/input/event*"
	Driver "libinput"
	Option "Tapping" "On"
	Option "NaturalScrolling" "Off"
EndSection
```

If the file does not exist, copy `40-libinput.conf` from `/usr/share/X11/xorg.conf.d/`.

## Window Manager

### dwm

If not already installed, install the required dependencies

```
sudo pacman -S libx11 libxft libxinerama
```

Install [my fork](https://github.com/icanalesm/dwm) of [dwm](https://dwm.suckless.org/)

```
git clone https://github.com/icanalesm/dwm.git
cd dwm
make
sudo make install
```

To execute `dwm` with `startx`, create `~/.xinitrc` and add `exec dwm` at the end of the file.

## Terminal Emulator

### st

Install [my fork](https://github.com/icanalesm/st) of [st](https://st.suckless.org/)

```
git clone https://github.com/icanalesm/st.git
cd st
make
sudo make install
```

## Desktop Notifications

### dunst

```
sudo pacman -S libnotify dunst
```

## Web Browser

### Firefox

```
sudo pacman -S firefox
```

## PDF Viewer

### zathura

```
sudo pacman -S zathura zathura-pdf-mupdf zathura-ps zathura-djvu
```

## Image Viewer

### feh

```
sudo pacman -S feh imagemagick
```

## Monitor Colour Calibration

### xcalib

```
sudo pacman -S xcalib
```

## Screen Colour Temperature

### redshift

```
sudo pacman -S redshift
```
