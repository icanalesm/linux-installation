---
title: Arch Linux - Installation
---

# Arch Linux - Installation

Personal [Arch Linux](https://www.archlinux.org) installation guide; this is part of
[my Linux installation guides](../index.md).

1. [Overview](#overview)
2. [Pre-Installation](#pre-installation)
3. [Installation](#installation)
4. [Configure the System](#configure-the-system)
5. [Reboot](#reboot)
6. [Post-Installation](#post-installation)

## Overview

The system has the following characteristics:

- [UEFI](https://en.wikipedia.org/wiki/Unified_Extensible_Firmware_Interface) mode
- Full disk encryption: [LUKS](https://en.wikipedia.org/wiki/Linux_Unified_Key_Setup) on the
  partitions
- Boot loader: [rEFInd](https://www.rodsbooks.com/refind)
- Network manager: [NetworkManager](https://networkmanager.dev)
- Firewall: [firewalld](https://firewalld.org)
- Time synchronization: [chrony](https://chrony-project.org)
- Display server: [Xorg](https://www.x.org)
- Sound server: [PipeWire](https://pipewire.org)
- Power management: [TLP](https://linrunner.de/tlp)

The instructions are based on the
[installation](https://wiki.archlinux.org/title/Installation_guide) and
[dm-crypt](https://wiki.archlinux.org/title/Dm-crypt) pages of the
[ArchWiki](https://wiki.archlinux.org/).

## Pre-Installation

Boot from the installation media.

### Set Console Keymap

```
loadkeys <map>
```

where `<map>` is one of the available layouts listed by `localectl list-keymaps`.

### Connect to the Internet

Verify that there is a working Internet connection

```
ping archlinux.org
```

If no connection is available, follow ArchWiki's
[connect to the internet](https://wiki.archlinux.org/title/Installation_guide#Connect_to_the_internet)
(or [Network configuration](https://wiki.archlinux.org/title/Network_configuration)).

### Update the System Clock

```
timedatectl set-ntp true
```

### Partition the Disks

The following partition scheme will be used:

| Partition | Size | Type | Mount point |
|---|---|---|---|
| [EFI system partition](https://en.wikipedia.org/wiki/EFI_system_partition) (ESP) | 1 GiB | EFI system | `/esp` (and a bind mount in `/boot`) |
| Root | 60 GiB | Linux LUKS | `/` |
| Home | Rest of the disk | Linux LUKS | `/home` |

The ESP also holds the kernel and the initramfs images (through the bind mount in `/boot`), so it
needs more space than the minimum for a boot loader alone.

In the rest of this guide, the device identifier and partition number (e.g., `sda1` or `nvme0n1p1`)
of the partitions above are identified as follows:

- ESP: `<devpart_ESP>`;
- Root: `<devpart_root>`;
- Home: `<devpart_home>`.

To manage partitions on a disk, execute

```
fdisk /dev/<dev>
```

where `<dev>` is the device identifier of the disk (e.g., `sda` or `nvme0n1`).

#### Create a New Partition Table

If needed, create a new GUID Partition Table (GPT). Creating a GPT on a disk with data on it will
erase all the data on the disk. To create a new GPT, on `fdisk`'s prompt type `g`.

#### Manage Partitions

- To create a new partition, on `fdisk`'s prompt:
  - Type `n`;
  - Specify the partition number;
  - Specify the first sector. It is advisable to use the default value;
  - Specify the last sector. It is advisable to specify it by using `+<size>[K|M|G|T]`.
- To change the partition type, on `fdisk`'s prompt:
  - Type `t`;
  - Specify the partition number;
  - Specify the partition type (press `L` to list all possible values).
- To list the partitions, on `fdisk`'s prompt type `p`.

To write the changes to disk, on `fdisk`'s prompt type `w`.

### Encrypt the Partitions

Set up the root and home partitions as encrypted LUKS2 partitions

```
cryptsetup luksFormat --verbose --verify-passphrase --type luks2 \
    --cipher aes-xts-plain64 --key-size 512 --pbkdf argon2id --iter-time 3000 \
    --sector-size 4096 --label cryptroot /dev/<devpart_root>
cryptsetup luksFormat --verbose --verify-passphrase --type luks2 \
    --cipher aes-xts-plain64 --key-size 512 --pbkdf argon2id --iter-time 3000 \
    --sector-size 4096 --label crypthome /dev/<devpart_home>
```

### Unlock the Encrypted Partitions

```
cryptsetup open --allow-discards --perf-no_read_workqueue --perf-no_write_workqueue \
    --persistent /dev/<devpart_root> cryptroot
cryptsetup open --allow-discards --perf-no_read_workqueue --perf-no_write_workqueue \
    --persistent /dev/<devpart_home> crypthome
```

- The `--persistent` option stores the other options in the LUKS2 header, so they are applied
  every time the partitions are unlocked, including at boot. To check them, run
  `cryptsetup luksDump /dev/<devpart_root>` and look for the `Flags` line.

Unlocking the partitions will map them to a new device name under `/dev/mapper` using the device
mapper. For example, the commands above will map `/dev/<devpart_root>` to `/dev/mapper/cryptroot`
and `/dev/<devpart_home>` to `/dev/mapper/crypthome`.

### Format the Partitions

```
mkfs.fat -F32 /dev/<devpart_ESP>
mkfs.ext4 /dev/mapper/cryptroot
mkfs.ext4 /dev/mapper/crypthome
```

### Mount the File Systems

Mount the root partition under `/mnt`, the ESP under `/mnt/esp` as well as a bind mount under
`/mnt/boot` and the home partition under `/mnt/home`

```
mount /dev/mapper/cryptroot /mnt
mount --mkdir /dev/<devpart_ESP> /mnt/esp
mkdir -p /mnt/esp/EFI/archlinux
mount --mkdir --bind /mnt/esp/EFI/archlinux /mnt/boot
mount --mkdir /dev/mapper/crypthome /mnt/home
```

## Installation

### Select the Mirrors

Packages to install are downloaded from mirror servers defined in `/etc/pacman.d/mirrorlist`. Edit
the file to assign the desired priority (the higher a mirror is placed in the file, the higher its
priority when downloading a package). This file will be copied to the new system.

### Install Initial Packages

```
pacstrap /mnt base linux linux-firmware <microcode> e2fsprogs dosfstools networkmanager vim
```

where `<microcode>` is `amd-ucode` for AMD processors or `intel-ucode` for Intel processors.

## Configure the System

### Generate `/etc/fstab`

```
genfstab -U /mnt >> /mnt/etc/fstab
```

In `/mnt/etc/fstab`:

- Check that it contains the ESP and a bind mount for `/boot`.
- Change `relatime` to `noatime`.

### Change Root into the New System

```
arch-chroot /mnt
```

### Time

```
ln -sf /usr/share/zoneinfo/<Region>/<City> /etc/localtime
```

where `<Region>` is one of the available options from `ls /usr/share/zoneinfo` and `<City>` is one
of the available options from `ls /usr/share/zoneinfo/<Region>`.

To generate `/etc/adjtime`, execute

```
hwclock --systohc
```

### Localisation

Update `/etc/locale.gen` by uncommenting the desired localisations, e.g., `en_GB.UTF-8`. To generate
them, execute

```
locale-gen
```

Create `/etc/locale.conf` and set the variables
[`LANG`](https://www.gnu.org/software/gettext/manual/gettext.html#Locale-Names) and
[`LANGUAGE`](https://www.gnu.org/software/gettext/manual/gettext.html#The-LANGUAGE-variable) to
the desired values, e.g.,

{: data-file="/etc/locale.conf"}
```
LANG=en_GB.UTF-8
LANGUAGE=en_GB
```

### Linux Console

Make the desired
[keymap](https://wiki.archlinux.org/title/Linux_console/Keyboard_configuration#Keymaps) and
[console font](https://wiki.archlinux.org/title/Linux_console#Fonts) persistent by setting
`KEYMAP` and `FONT` in `/etc/vconsole.conf`, e.g.,

{: data-file="/etc/vconsole.conf"}
```
KEYMAP=uk
FONT=Lat2-Terminus16
```

### Network Configuration

Create `/etc/hostname` and set the desired hostname `<hostname>`

{: data-file="/etc/hostname"}
```
<hostname>
```

Create `/etc/hosts` and add matching entries

{: data-file="/etc/hosts"}
```
127.0.0.1    localhost
::1          localhost
127.0.1.1    <hostname>
```

If the system has a permanent IP address, it should be used instead of `127.0.1.1`.

### Network Manager - NetworkManager

Enable NetworkManager to start at boot

```
systemctl enable NetworkManager.service
systemctl enable NetworkManager-dispatcher.service
```

### Configure `mkinitcpio`

Update `/etc/mkinitcpio.conf` so that it contains the following hooks (see
[dm-crypt/System configuration](https://wiki.archlinux.org/title/Dm-crypt/System_configuration#mkinitcpio))

{: data-file="/etc/mkinitcpio.conf"}
```
...
HOOKS=(base udev keyboard autodetect microcode modconf kms keymap consolefont block encrypt filesystems fsck)
...
```

- `keyboard` appears before `autodetect` so that the drivers for all keyboards are included, not
  only for those connected when the initramfs is generated (e.g., to enter the passphrase with an
  external keyboard).
- `microcode` appears after `autodetect` so that only the microcode for the system's processor is
  included.
- `keymap` appears before `encrypt` so that the encryption passphrase is entered using the keymap
  specified in `/etc/vconsole.conf`; otherwise, the default US keymap is used.
- `consolefont` loads the console font specified in `/etc/vconsole.conf` in early userspace.
- `encrypt` must appear after the `udev` hook.

Regenerate the initramfs

```
mkinitcpio -p linux
```

### Set Root Password

```
passwd
```

### Boot Loader - rEFInd

rEFInd is installed in the ESP, in the directory `<rEFInd_dir>` and with the file name
`<rEFInd_efi>`. Both depend on how the firmware finds the boot loader:

| Firmware | `<rEFInd_dir>` | `<rEFInd_efi>` |
|---|---|---|
| Boots the entries in its boot menu (most PCs) | `/esp/EFI/refind` | `refind_x64.efi` |
| Only boots the fallback path (e.g., Macs) | `/esp/EFI/BOOT` | `bootx64.efi` |

In the second case, if `/esp/EFI/BOOT` already exists (e.g., with Windows' fallback loader), move
it or delete it first.

Install rEFInd

```
pacman -S refind
```

and copy its sample configuration file into the ESP

```
mkdir -p <rEFInd_dir>
cp /usr/share/refind/refind.conf-sample <rEFInd_dir>/refind.conf
```

Copy the rEFInd boot manager and its icons from the package into the ESP. The copy is done with the
script `/usr/local/bin/refind-update-esp`, so that it can be repeated automatically after each
update of the package (see the pacman hook below). The file system drivers in
`/usr/share/refind/drivers_x64` are not copied, because the kernel and the initramfs are in the ESP,
which the firmware can already read (see rEFInd's
[page on drivers](https://www.rodsbooks.com/refind/drivers.html)).

{: data-file="/usr/local/bin/refind-update-esp"}
```
#!/bin/sh
# Copy the rEFInd boot manager and its icons from the refind package to the ESP
set -e

refind_dir=<rEFInd_dir>
refind_efi=<rEFInd_efi>

cp /usr/share/refind/refind_x64.efi "$refind_dir/$refind_efi"
cp -r /usr/share/refind/icons "$refind_dir/"
echo "$refind_dir/refind.conf was not updated; compare it with /usr/share/refind/refind.conf-sample for new options."
```

Make the script executable and run it

```
chmod 755 /usr/local/bin/refind-update-esp
refind-update-esp
```

Updating the package does not update the rEFInd files in the ESP. To run the script automatically
after each update, create the following pacman hook (create the directory `/etc/pacman.d/hooks`
first if it does not exist)

{: data-file="/etc/pacman.d/hooks/refind.hook"}
```
[Trigger]
Operation = Upgrade
Type = Package
Target = refind

[Action]
Description = Updating rEFInd in the ESP...
When = PostTransaction
Exec = /usr/local/bin/refind-update-esp
```

The boot option for this installation is a
[manual boot stanza](https://www.rodsbooks.com/refind/configfile.html#stanzas), which also sets the
kernel parameters required to boot from an encrypted root partition:

- `cryptdevice`: parsed by `mkinitcpio`'s `encrypt` hook to identify the encrypted root partition,
  so that the system prompts for its passphrase at boot;
- `root`: specifies the device of the decrypted root file system.

Create the boot stanza at the end of `<rEFInd_dir>/refind.conf`

{: data-file="<rEFInd_dir>/refind.conf"}
```
...
menuentry "Arch Linux" {
    volume    "<PARTUUID_ESP>"
    loader    /EFI/archlinux/vmlinuz-linux
    initrd    /EFI/archlinux/initramfs-linux.img
    options   "cryptdevice=UUID=<UUID_root>:cryptroot root=/dev/mapper/cryptroot"
}
```

where `<PARTUUID_ESP>` is the PARTUUID of `/dev/<devpart_ESP>` and `<UUID_root>` is the UUID of
`/dev/<devpart_root>`. The PARTUUID and UUID can be obtained with `blkid`.

If the firmware boots the entries in its boot menu (first row of the table above), add rEFInd to the
boot menu and make it the first boot option

```
efibootmgr --create --disk /dev/<dev> --part <num_ESP> \
    --loader /EFI/refind/refind_x64.efi --label rEFInd
```

where `<dev>` is the device identifier of the disk containing the ESP (e.g., `sda` or `nvme0n1`)
and `<num_ESP>` is the partition number of the ESP (e.g., `1` for `sda1` or `nvme0n1p1`). To check
the entry and the boot order, run `efibootmgr -v`.

If rEFInd does not start after rebooting, the firmware ignores boot entries created from the
operating system. In that case, add the entry from the firmware setup instead, selecting the file
`\EFI\refind\refind_x64.efi` on the ESP, and move it to the top of the boot order.

### Unlock the Home Partition at Boot

Create a key file for unlocking the home partition, or use an existing one, and set the correct
permissions. The key file is stored in `/etc/cryptsetup-keys.d/` and named `crypthome.key` after
the mapped device of the home partition, so that systemd finds it automatically at boot (see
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

`umask 077` makes the file readable only by `root` from the moment it is created. It runs in a
subshell, so it does not affect the rest of the session.

Add a keyslot for the key file to the LUKS header

```
cryptsetup luksAddKey /dev/<devpart_home> /etc/cryptsetup-keys.d/crypthome.key
```

Update `/etc/crypttab` for automatically unlocking the home partition at boot (with `none` as the
key file, systemd loads `/etc/cryptsetup-keys.d/crypthome.key`)

{: data-file="/etc/crypttab"}
```
crypthome    UUID=<UUID_home>    none
```

where `<UUID_home>` is the UUID of `/dev/<devpart_home>`.

### Periodic TRIM

If the system is installed on an SSD, check that it supports TRIM

```
lsblk --discard
```

Non-zero values in the `DISC-GRAN` and `DISC-MAX` columns mean that the device supports TRIM. If
it does, enable [periodic TRIM](https://wiki.archlinux.org/title/Solid_state_drive#Periodic_TRIM)

```
systemctl enable fstrim.timer
```

TRIM reaches the SSD because the encrypted partitions are unlocked with `--allow-discards` (see
[Unlock the Encrypted Partitions](#unlock-the-encrypted-partitions)).

## Reboot

Exit the chroot environment by executing `exit` or pressing <kbd>Ctrl</kbd>+<kbd>D</kbd>. Then,
unmount all partitions

```
umount -R /mnt
```

Restart the machine by executing `reboot`.

## Post-Installation

Configure the system following the [post-installation guide](postinstallation.md). Also, take a look
at the [post-installation guides](../index.md#arch-linux) for different devices.
