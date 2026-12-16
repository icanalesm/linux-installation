---
title: Arch Linux - Post-installation - MacBook Pro 9.2
---

# Arch Linux - Post-installation<br>MacBook Pro 9.2

Personal [Arch Linux](https://www.archlinux.org) post-installation guide for a MacBook Pro 9.2. This
guide is a complement of [my Arch Linux post-installation guide](postinstallation.md) and is part of
[my Linux installation guide](../index.md).

It will be assumed that this guide is done using an unprivileged user.

## Wi-Fi

### Broadcom 4331

```
$ sudo pacman -S linux-headers broadcom-wl-dkms
```

## X Window System

### Keyboard and touchpad configuration

#### Function keys

The behaviour of <kbd>fn</kbd>+<kbd>F&lt;num&gt;</kbd> is configured by the `fnmode` option of the
`hid_apple` kernel module. Set the configuration in `/etc/modprobe.d/mbp.conf`:

- To disable the <kbd>fn</kbd> key, add the following line:

  {: data-file="/etc/modprobe.d/mbp.conf"}
  ```
  options hid_apple fnmode=0
  ```

- To get <kbd>F&lt;num&gt;</kbd> by pressing <kbd>fn</kbd>+<kbd>F&lt;num&gt;</kbd>, add the
  following line:

  {: data-file="/etc/modprobe.d/mbp.conf"}
  ```
  options hid_apple fnmode=1
  ```

- To get <kbd>F&lt;num&gt;</kbd> by pressing <kbd>F&lt;num&gt;</kbd>, add the following line:

  {: data-file="/etc/modprobe.d/mbp.conf"}
  ```
  options hid_apple fnmode=2
  ```

## Sound

### Configure controller

Add to `/etc/modprobe.d/mbp.conf` the following line:

{: data-file="/etc/modprobe.d/mbp.conf"}
```
options snd_hda_intel model=intel-mac-auto
```
