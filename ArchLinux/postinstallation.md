---
title: Arch Linux - Post-installation
---

# Arch Linux - Post-installation

Personal [Arch Linux](https://www.archlinux.org) post-installation guide; this is part of
[my Linux installation guide](../index.md).

**WARNING**: Put special attention when installing packages from the
[AUR](https://aur.archlinux.org/). Carefully check the
[PKGBUILD](https://wiki.archlinux.org/title/PKGBUILD), any *.install* files and any other files in
the package for malicious or dangerous commands.

## Privilege elevation

### sudo

As the `root` user

```
$ pacman -S sudo
```

then open `/etc/sudoers` using `visudo`

```
$ EDITOR=vim visudo
```

and uncomment the line `%wheel ALL=(ALL:ALL) ALL` to allow members of the `wheel` group to run
commands as other users.

## Create unprivileged user

As the `root` user, create a non-privileged user `<user>`

```
$ useradd -U -u <uid> -m -k /dev/null <user>
$ passwd <user>
```

where `<uid>` is the user ID. Add `<user>` to the `wheel` group

```
$ usermod -aG wheel <user>
```

It will be assumed that the rest of this guide is done using an unprivileged user.

## General packages

```
$ sudo pacman -S base-devel man-db man-pages openssh tmux rsync git p7zip bc htop tree
```

## Microcode

For AMD processors

```
$ sudo pacman -S amd-ucode
```

For Intel processors

```
$ sudo pacman -S intel-ucode
```

The boot loader must be configured to load either `amd-ucode.img` or `intel-ucode.img` as the first
initrd. The section below shows how to configure rEFInd. (See the
[ArchWiki](https://wiki.archlinux.org/title/Microcode#Configuration) for other boot loaders.)

## Kernel parameters

- Microcode: `initrd=\EFI\archlinux\amd-ucode.img` or `initrd=\EFI\archlinux\intel-ucode.img`.
- Specify that the root device is mounted as read-write instead of read-only (see
  [this](https://bbs.archlinux.org/viewtopic.php?pid=1303683#p1303683)): `rw`.
- Silent boot: `quiet loglevel=3 udev.log_priority=3`.

The parameters above must be placed in the corresponding
[boot stanza](https://www.rodsbooks.com/refind/configfile.html#stanzas) in
`/esp/EFI/refind/refind.conf`

{: data-file="/esp/EFI/refind/refind.conf"}
```
...
menuentry "Arch Linux" {
    volume    "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
    loader    /EFI/archlinux/vmlinuz-linux
    initrd    /EFI/archlinux/initramfs-linux.img
    options   "cryptdevice=UUID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx:cryptroot root=/dev/mapper/cryptroot rw quiet loglevel=3 udev.log_priority=3 initrd=\EFI\archlinux\intel-ucode.img"
}
```

## Linux console

Make the desired [console font](https://wiki.archlinux.org/title/Linux_console#Fonts) persistent by
setting `FONT` in `/etc/vconsole.conf`

{: data-file="/etc/vconsole.conf"}
```
FONT=<font>
```

## Boot loader

### rEFInd

Get rEFInd themes and copy the relevant files to the ESP

```
$ git clone https://github.com/bobafetthotmail/refind-theme-regular.git
$ git clone https://github.com/htower/refind-theme-regular-black.git
$ sudo mkdir -p /esp/EFI/refind/theme/icons
$ sudo cp refind-theme-regular/icons/256-96/* /esp/EFI/refind/theme/icons
$ sudo cp refind-theme-regular-black/icons/256-96/bg.png /esp/EFI/refind/theme/icons/bg_black.png
$ sudo cp refind-theme-regular-black/icons/256-96/selection-big.png /esp/EFI/refind/theme/icons/selection_black-big.png
$ sudo cp refind-theme-regular-black/icons/256-96/selection-small.png /esp/EFI/refind/theme/icons/selection_black-small.png
```

Comment out all configuration values in `/esp/EFI/refind/refind.conf` and include the file
`myconf.conf`

{: data-file="/esp/EFI/refind/refind.conf"}
```
...
include myconf.conf
...
```

Create `/esp/EFI/refind/myconf.conf` with the following content

{: data-file="/esp/EFI/refind/myconf.conf"}
```
timeout 20
use_nvram false
hideui label,singleuser,hints
use_graphics_for linux,osx,windows
showtools shell,gdisk,memtest,mok_tool,apple_recovery,windows_recovery,about,hidden_tags,firmware,reboot,exit

icons_dir theme/icons
big_icon_size 128
small_icon_size 48
banner theme/icons/bg_black.png
selection_big theme/icons/selection_black-big.png
selection_small theme/icons/selection_black-small.png
```

## Firewall

### firewalld

```
$ sudo pacman -S firewalld
$ sudo systemctl enable --now firewalld.service
```

## NTP

### chrony

```
$ sudo pacman -S chrony
```

Apply the following configuration in `/etc/chrony.conf`:

{: data-file="/etc/chrony.conf"}
```
...
pool 2.pool.ntp.org iburst maxsources 4
...
```

`systemd-timesyncd.service` is in conflict with `chronyd.service`, so disable it first and then
enable `chronyd.service`

```
$ sudo systemctl disable systemd-timesyncd.service
$ sudo systemctl enable chronyd.service
```

Install the dispatcher script

```
$ sudo cp /usr/share/doc/chrony/examples/chrony.nm-dispatcher.onoffline /etc/NetworkManager/dispatcher.d/20-chrony-onoffline.sh
$ sudo chmod 700 /etc/NetworkManager/dispatcher.d/20-chrony-onoffline.sh
```

## Power management

### TLP

```
$ sudo pacman -S ethtool smartmontools tlp tlp-rdw
$ sudo systemctl enable tlp.service
```

Mask systemd services to avoid conflicts with TLP's radio device switching options

```
$ sudo systemctl mask systemd-rfkill.service
$ sudo systemctl mask systemd-rfkill.socket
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
$ sudo pacman -S pipewire wireplumber pipewire-alsa pipewire-pulse pipewire-jack pavucontrol
```

## Bluetooth

```
$ sudo pacman -S bluez bluez-utils
```

## Backlight control

### brightnessctl

```
$ sudo pacman -S brightnessctl
```

## Fonts

```
$ sudo pacman -S ttf-ibm-plex otf-font-awesome
```

## Printing

```
$ sudo pacman -S cups cups-pdf
$ sudo systemctl enable --now cups.socket
```

## X Window System

```
$ sudo pacman -S xorg-server xorg-xinit xorg-xrandr
```

### Keyboard and touchpad configuration

#### Touchpad - Tap-to-click and correct scrolling

Add `Option "Tapping" "On"` and `Option "NaturalScrolling" "Off"` to the *touchpad* section in
`/etc/X11/xorg.conf.d/40-libinput.conf`:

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

## Window manager

### dwm

If not already installed, install the required dependencies

```
$ sudo pacman -S libx11 libxft libxinerama
```

Install [my fork](https://github.com/icanalesm/dwm) of [dwm](https://dwm.suckless.org/)

```
$ git clone https://github.com/icanalesm/dwm.git
$ cd dwm
$ make
$ sudo make install
```

To execute `dwm` with `startx`, create `~/.xinitrc` and add `exec dwm` at the end of the file.

## Terminal emulator

### st

Install [my fork](https://github.com/icanalesm/st) of [st](https://st.suckless.org/):

```
$ git clone https://github.com/icanalesm/st.git
$ cd st
$ make
$ sudo make install
```

## Desktop notifications

### dunst

```
$ sudo pacman -S libnotify dunst
```

## Web browser

### Firefox

```
$ sudo pacman -S firefox
```

## PDF viewer

### zathura

```
$ sudo pacman -S zathura zathura-pdf-mupdf zathura-ps zathura-djvu
```

## Image viewer

### feh

```
$ sudo pacman -S feh imagemagick
```

## Monitor colour calibration

### xcalib

```
$ sudo pacman -S xcalib
```

## Screen colour temperature

### redshift

```
$ sudo pacman -S redshift
```
