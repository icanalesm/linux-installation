#!/bin/sh

# Configure a new Arch Linux system following the installation guide (installation.md), from
# "Configure the System" onwards. Run it as root inside the chroot (arch-chroot -S /mnt). It is
# assumed that
#
# - the disks are partitioned, encrypted, formatted and mounted as described in the guide,
# - the packages were installed with
#   pacstrap -K /mnt base linux linux-firmware <microcode> e2fsprogs dosfstools networkmanager vim
# - /etc/fstab was generated with genfstab.
#
# After running this script, the following tasks must still be done:
#
# - Check that /etc/fstab contains the ESP and the bind mount for /boot
# - Install rEFInd (run rEFInd/rEFInd-setup.sh), create the boot stanza and, if needed, add the
#   efibootmgr entry
# - Device-specific steps for the installation (e.g., the Wi-Fi driver on the MacBook)

set -eu

region=
city=
locale_name=en_GB.UTF-8
locale_charset=UTF-8
locale_langs=en_GB
vconsole_keymap=us
vconsole_font=Lat2-Terminus16
hostname=
# Partition of the encrypted home, without /dev (e.g., nvme0n1p3)
devpart_home=
# Existing key file to unlock the home partition; leave empty to create a new one
home_keyfile=

# Check run parameters; nothing is changed unless all of them pass

if [ "$(id -u)" -ne 0 ]; then
    echo "This script must be run as root." >&2
    exit 1
fi

for var in region city hostname devpart_home; do
    eval "value=\$$var"
    if [ -z "$value" ]; then
        echo "Set $var at the top of this script." >&2
        exit 1
    fi
done

failed=no
fail() {
    echo "$1" >&2
    failed=yes
}
if [ ! -f "/usr/share/zoneinfo/$region/$city" ]; then
    fail "Time zone $region/$city not found in /usr/share/zoneinfo."
fi
if ! grep -Eq "^#?$locale_name ${locale_charset}[[:space:]]*\$" /etc/locale.gen; then
    fail "Locale $locale_name $locale_charset not found in /etc/locale.gen."
fi
if [ -z "$(find /usr/share/kbd/keymaps -name "$vconsole_keymap.map.gz")" ]; then
    fail "Keymap $vconsole_keymap not found in /usr/share/kbd/keymaps."
fi
if [ -z "$(find /usr/share/kbd/consolefonts -name "$vconsole_font.*")" ]; then
    fail "Console font $vconsole_font not found in /usr/share/kbd/consolefonts."
fi
if ! cryptsetup isLuks "/dev/$devpart_home"; then
    fail "/dev/$devpart_home is not a LUKS partition."
fi
if [ -n "$home_keyfile" ] && [ ! -f "$home_keyfile" ]; then
    fail "Key file $home_keyfile not found."
fi
if [ "$failed" = yes ]; then
    exit 1
fi

# /etc/fstab: noatime instead of relatime

sed -i 's/relatime/noatime/g' /etc/fstab

# Time

ln -sf "/usr/share/zoneinfo/$region/$city" /etc/localtime
hwclock --systohc

# Localisation

sed -i "s/^#$locale_name $locale_charset/$locale_name $locale_charset/" /etc/locale.gen
locale-gen
printf 'LANG=%s\nLANGUAGE=%s\n' "$locale_name" "$locale_langs" > /etc/locale.conf

# Linux console

printf 'KEYMAP=%s\nFONT=%s\n' "$vconsole_keymap" "$vconsole_font" > /etc/vconsole.conf

# Network configuration

printf '%s\n' "$hostname" > /etc/hostname

# NetworkManager

systemctl enable NetworkManager.service
systemctl enable NetworkManager-dispatcher.service

# mkinitcpio

sed -i 's/^HOOKS=.*/HOOKS=(base udev keyboard autodetect microcode modconf kms keymap consolefont block encrypt filesystems fsck)/' /etc/mkinitcpio.conf
mkinitcpio -P

# Unlock the home partition at boot

key=/etc/cryptsetup-keys.d/crypthome.key
[ -d /etc/cryptsetup-keys.d ] || mkdir -m 700 /etc/cryptsetup-keys.d
if [ ! -e "$key" ]; then
    if [ -n "$home_keyfile" ]; then
        (umask 077; cp "$home_keyfile" "$key")
    else
        (umask 077; dd bs=512 count=4 if=/dev/random of="$key" iflag=fullblock)
    fi
fi
chmod 600 "$key"
if ! cryptsetup open --test-passphrase --key-file "$key" "/dev/$devpart_home" 2>/dev/null; then
    echo "Adding the key file to /dev/$devpart_home; enter an existing passphrase of the partition"
    # Ask again while the passphrase is wrong (exit code 2); stop on any other error
    while :; do
        status=0
        cryptsetup luksAddKey "/dev/$devpart_home" "$key" || status=$?
        [ "$status" -eq 2 ] || break
        echo "Wrong passphrase; try again." >&2
    done
    [ "$status" -eq 0 ] || exit "$status"
fi
if ! grep -q '^crypthome[[:space:]]' /etc/crypttab; then
    printf 'crypthome    UUID=%s    none\n' "$(blkid -s UUID -o value "/dev/$devpart_home")" >> /etc/crypttab
fi

# Root password (last, so that a mistyped password does not stop the previous steps)

echo "Set the root password"
if ! passwd; then
    echo "The root password was not set; set it with passwd before rebooting." >&2
fi

echo "Done. Now install rEFInd and create the boot stanza (see the guide)."
