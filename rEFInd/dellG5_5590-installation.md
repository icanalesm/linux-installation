---
title: "Arch Linux - Dell G5 5590: EFI boot using rEFInd"
---

# Arch Linux - Dell G5 5590<br>EFI boot using rEFInd

1. [Introduction](#introduction)
2. [Make Arch Linux bootable using rEFInd](#make-arch-linux-bootable-using-refind)

## Introduction

This guide shows how to install [Arch Linux](https://www.archlinux.org) in
[UEFI](https://en.wikipedia.org/wiki/Extensible_Firmware_Interface) mode on a Dell G5 5590. The
installation will have the following characteristics:

- the computer has Linux and Windows installed, and
- [rEFInd](http://www.rodsbooks.com/refind) is used as boot manager.

It will be assumed that

- Windows is already installed;
- the EFI partition used to install Arch Linux is the same EFI partition used by Windows, and
- a [USB installer](https://wiki.archlinux.org/index.php/USB_flash_installation_media) is used.

### Partition scheme

The following partition scheme will be used:

| Mount point | Type | Comments |
|---|---|---|
| `/boot/EFI` | EFI partition | |
| `/` | ext4 | root partition |
| `/home` | ext4 | home partition |
| `swap` | swap | in a non solid-state drive |

### Installation

Follow either the
[ArchWiki's installation guide](https://wiki.archlinux.org/index.php/Installation_guide) or
[my installation guide](../ArchLinux/installation.md) up to and including the step before **Boot
loader**, considering the following:

- When partitioning the disks, do not create a new EFI partition.
- Using `fdisk`, find the EFI partition created for the Windows installation. This will be the EFI
  partition for Arch Linux.
- When formatting the partitions, do not format the EFI partition.
- When mounting the file systems, mount the EFI partition in `/mnt/boot/efi`.

Then continue with this guide.

## Make Arch Linux bootable using rEFInd

Switch to an unprivileged user `<user>`

```
$ su <user>
$ cd ~
```

### Manual installation of rEFInd

Get the latest version of rEFInd, decompress the file and change directory to `refind-<version>`.
Then execute

```
$ sudo cp -r refind /boot/efi/EFI/
$ cd /boot/efi/EFI/refind
$ sudo rm refind_ia32.efi refind_aa64.efi
$ sudo rm -r drivers_ia32 drivers_aa64 tools_ia32 tools_aa64
$ mv refind.conf-sample refind.conf
```

### Make rEFInd the default boot option

Restart the computer and access the BIOS setup. Under "Settings - General - Boot Sequence" do the
following:

- Select "Add Boot Option".
- Set the value *rEFInd* in "Boot Option Name".
- Select the file to boot. From the drop down menu "File System", find the one that has the
  directory *refind* and select the file *refind_x64.efi*.
- In "Boot Sequence", select *rEFInd* and use the arrows to place this entry at the top of the list.
- Save the changes and exit the BIOS setup.
