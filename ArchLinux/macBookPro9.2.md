---
title: Arch Linux - MacBook Pro 9.2
---

# Arch Linux - MacBook Pro 9.2

Personal [Arch Linux](https://www.archlinux.org) guide for a MacBook Pro 9.2. This guide is a
complement of my Arch Linux [post-installation](postinstallation.md) and
[graphical environment](graphical-environment.md) guides, and is part of
[my Linux installation guides](../index.md).

## Wi-Fi

### Broadcom 4331

Install the driver from the chroot during the installation (before rebooting), since the installed
system has no Wi-Fi without it

```
pacman -S linux-headers broadcom-wl-dkms
```

If a wired connection is available, it can also be installed after the installation with `sudo`.

## Keyboard

### Function Keys

The behaviour of <kbd>fn</kbd>+<kbd>F&lt;num&gt;</kbd> is configured by the `fnmode` option of the
`hid_apple` kernel module. Set the configuration in `/etc/modprobe.d/mbp.conf`:

- To disable the <kbd>fn</kbd> key, add the following line

  {: data-file="/etc/modprobe.d/mbp.conf"}
  ```
  options hid_apple fnmode=0
  ```

- To get <kbd>F&lt;num&gt;</kbd> by pressing <kbd>fn</kbd>+<kbd>F&lt;num&gt;</kbd>, add the
  following line

  {: data-file="/etc/modprobe.d/mbp.conf"}
  ```
  options hid_apple fnmode=1
  ```

- To get <kbd>F&lt;num&gt;</kbd> by pressing <kbd>F&lt;num&gt;</kbd>, add the following line

  {: data-file="/etc/modprobe.d/mbp.conf"}
  ```
  options hid_apple fnmode=2
  ```

Then, regenerate the initramfs, since `hid_apple` is loaded from it at boot

```
sudo mkinitcpio -P
```

## Sound

### Configure Controller

Add to `/etc/modprobe.d/mbp.conf` the following line

{: data-file="/etc/modprobe.d/mbp.conf"}
```
options snd_hda_intel model=intel-mac-auto
```
