---
title: Arch Linux - Graphical Environment
---

# Arch Linux - Graphical Environment

Personal [Arch Linux](https://www.archlinux.org) guide for setting up a graphical environment with
[my fork of dwm](https://github.com/icanalesm/dwm) as the window manager. This guide continues
[my Arch Linux post-installation guide](postinstallation.md) and is part of
[my Linux installation guides](../index.md).

## Overview

This guide sets up the following components:

- Display server: [Xorg](https://www.x.org)
- Notification daemon: [dunst](https://dunst-project.org)
- Window manager: [my fork of dwm](https://github.com/icanalesm/dwm), together with the programs
  that its configuration uses (e.g., the terminal emulator and the application launcher)

## Display Server - Xorg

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

## Desktop Notifications - dunst

```
sudo pacman -S libnotify dunst
```

## Window Manager - dwm

Install the header files needed to build [dwm](https://dwm.suckless.org)

```
sudo pacman -S libx11 libxft libxinerama
```

Then, install [my fork of dwm](https://github.com/icanalesm/dwm) and the programs that its
configuration uses following its [README](https://github.com/icanalesm/dwm#readme).

## Applications

Install applications following the [applications guide](applications.md).
