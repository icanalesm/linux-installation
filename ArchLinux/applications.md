---
title: Arch Linux - Applications
---

# Arch Linux - Applications

Personal [Arch Linux](https://www.archlinux.org) guide for installing applications. This guide
continues [my Arch Linux graphical environment guide](graphical-environment.md) and is part of
[my Linux installation guides](../index.md).

## Command-Line Utilities

```
sudo pacman -S tmux rsync wget unzip p7zip bc htop tree iperf3
```

## Volume Control - pavucontrol

```
sudo pacman -S pavucontrol
```

## Web Browser - Firefox

```
sudo pacman -S firefox
```

## Printing - CUPS

```
sudo pacman -S cups cups-pdf
sudo systemctl enable --now cups.socket
```

## PDF Viewer - zathura

```
sudo pacman -S zathura zathura-pdf-mupdf zathura-ps zathura-djvu
```

## Image Viewer - feh

```
sudo pacman -S feh imagemagick
```

## Monitor Colour Calibration - xcalib

```
sudo pacman -S xcalib
```

## Screen Colour Temperature - redshift

```
sudo pacman -S redshift
```

## Gaming

### Enable the multilib Repository

Uncomment the following lines in `/etc/pacman.conf`

{: data-file="/etc/pacman.conf"}
```
...
[multilib]
Include = /etc/pacman.d/mirrorlist
...
```

and update the system

```
sudo pacman -Syu
```

### Install Graphics Drivers

Install the corresponding OpenGL and Vulkan drivers and their 32-bit versions (see
[Graphics processing unit](https://wiki.archlinux.org/title/Graphics_processing_unit#Installation)):

- AMD
  ```
  sudo pacman -S mesa vulkan-radeon lib32-mesa lib32-vulkan-radeon
  ```

- Intel
  ```
  sudo pacman -S mesa vulkan-intel lib32-mesa lib32-vulkan-intel
  ```

- NVIDIA
  ```
  sudo pacman -S nvidia-utils lib32-nvidia-utils
  ```

### GameMode

```
sudo pacman -S gamemode lib32-gamemode
```

Add the user `<user>` to the `gamemode` group (group membership takes effect from the next login)

```
sudo usermod -aG gamemode <user>
```

### MangoHud

```
sudo pacman -S mangohud lib32-mangohud
```

### Steam

If the `en_US.UTF-8` locale was not generated during the installation, uncomment it in
`/etc/locale.gen` and generate the locales

```
sudo locale-gen
```

Install Steam

```
sudo pacman -S steam
```

For better performance and compatibility with Windows games (see
[Steam Installation](https://wiki.archlinux.org/title/Steam#Installation) and
[NTSync](https://wiki.archlinux.org/title/Wine#NTSync)), install `ntsync-autoload` to load the
`ntsync` kernel module at boot

```
sudo pacman -S --asdeps ntsync-autoload
```

The module is loaded from the next boot; to load it now, execute

```
sudo modprobe ntsync
```

To add a new library, create its directory and make the user its owner

```
sudo mkdir <library_dir>
sudo chown <user>:<user> <library_dir>
```

where `<library_dir>` is the directory for the library and `<user>` is the user. Then, add the
directory as a library folder in Steam under "Settings > Storage".

To use [GameMode](#gamemode) and [MangoHud](#mangohud) in a game, set its launch options in Steam to

```
mangohud gamemoderun %command%
```
