---
title: Linux installation
---

# Linux installation

Personal guide (instructions and notes) for installing and configuring a Linux-based system.

1. [Overview](#overview)
2. [Guides](#guides)
   - [Arch Linux](#arch-linux)

([View old guides](old/index.html).)

## Overview

This is a personal guide for installing a Linux-based system in
[UEFI](https://en.wikipedia.org/wiki/Unified_Extensible_Firmware_Interface) mode with full disk
encryption. Encryption is done using [LUKS](https://en.wikipedia.org/wiki/Linux_Unified_Key_Setup)
on the partitions (see the
[ArchWiki](https://wiki.archlinux.org/title/Dm-crypt/Encrypting_an_entire_system#LUKS_on_a_partition)).

The system has the following characteristics:

- Boot loader: [rEFInd](https://www.rodsbooks.com/refind)
- Network manager: [NetworkManager](https://networkmanager.dev)
- Firewall: [firewalld](https://firewalld.org)
- Time synchronization: [chrony](https://chrony-project.org)
- Power management: [TLP](https://linrunner.de/tlp)
- Display server: [Xorg](https://www.x.org)
- Sound server: [PipeWire](https://pipewire.org)

## Guides

### Arch Linux

- Installation \[[view](ArchLinux/installation.md)\]
- Post-installation \[[view](ArchLinux/postinstallation.md)\]
  - MacBook Pro 9.2 \[[view](ArchLinux/macBookPro9.2-postinstallation.md)\]
  - Dell G5 5590 \[[view](ArchLinux/dellG5_5590-postinstallation.md)\]
