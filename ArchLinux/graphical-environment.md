---
title: Arch Linux - Graphical Environment
---

# Arch Linux - Graphical Environment

Personal [Arch Linux](https://www.archlinux.org) guide for setting up the graphical environment.
This guide continues [my Arch Linux post-installation guide](postinstallation.md) and is part of
[my Linux installation guides](../index.md).

## Overview

This guide sets up the following components:

- Display server: [Xorg](https://www.x.org)
- Window manager: [dwm](https://dwm.suckless.org)
- Terminal emulator: [st](https://st.suckless.org)
- Notification daemon: [dunst](https://dunst-project.org)

## X Window System

```
sudo pacman -S xorg-server xorg-xinit xorg-xrandr
```

### Touchpad Configuration

Create a configuration snippet for touchpads that enables tap-to-click and disables natural
scrolling

{: data-file="/etc/X11/xorg.conf.d/30-touchpad.conf"}
```
Section "InputClass"
	Identifier "touchpad"
	Driver "libinput"
	MatchIsTouchpad "on"
	Option "Tapping" "On"
	Option "NaturalScrolling" "Off"
EndSection
```

## Fonts

```
sudo pacman -S ttf-ibm-plex otf-font-awesome
```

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

## Volume Control

### pavucontrol

```
sudo pacman -S pavucontrol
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
