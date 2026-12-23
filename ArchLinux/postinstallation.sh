#!/bin/sh

# Configure the system following the post-installation guide (postinstallation.md). Run it as root
# after the first boot.
#
# The rEFInd theme is set up by rEFInd/rEFInd-setup.sh. The following sections of the guide are not
# covered by this script and must be done by hand:
#
# - Kernel Parameters (in the boot stanza)
# - Solid State Drive
# - Privilege Elevation
# - Create Unprivileged User
#
# Device-specific steps are in the device-specific guides.

set -eu

# Partition of the encrypted home, without /dev (e.g., nvme0n1p3)
devpart_home=
# Existing key file to unlock the home partition; leave empty to create a new one
home_keyfile=
# Set to yes if the system is a laptop (installs and configures TLP)
laptop=yes
# Disks managed by TLP (e.g., "nvme0n1 sda")
tlp_disk_devices=

# Check run parameters; nothing is changed unless all of them pass

if [ "$(id -u)" -ne 0 ]; then
    echo "This script must be run as root." >&2
    exit 1
fi

# shellcheck disable=SC2043 # a single variable for now
for var in devpart_home; do
    eval "value=\$$var"
    if [ -z "$value" ]; then
        echo "Set $var at the top of this script." >&2
        exit 1
    fi
done
case "$laptop" in
    yes | no) ;;
    *) echo "Set laptop to yes or no at the top of this script." >&2; exit 1 ;;
esac
if [ "$laptop" = yes ] && [ -z "$tlp_disk_devices" ]; then
    echo "Set tlp_disk_devices at the top of this script." >&2
    exit 1
fi

failed=no
fail() {
    echo "$1" >&2
    failed=yes
}
if ! cryptsetup isLuks "/dev/$devpart_home"; then
    fail "/dev/$devpart_home is not a LUKS partition."
fi
if ! grep -q '^crypthome[[:space:]]' /etc/crypttab; then
    fail "/etc/crypttab has no line for crypthome (see the installation guide)."
fi
if [ -n "$home_keyfile" ] && [ ! -f "$home_keyfile" ]; then
    fail "Key file $home_keyfile not found."
fi
if [ "$failed" = yes ]; then
    exit 1
fi

# Unlock the home partition with a key file (loaded automatically through /etc/crypttab)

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

# Firewall

pacman -S --needed firewalld
systemctl enable --now firewalld.service

# General packages

pacman -S --needed base-devel man-db man-pages openssh tmux rsync git wget unzip p7zip bc htop tree

# Time synchronisation

pacman -S --needed chrony
sed -i 's/^pool .*/pool 2.pool.ntp.org iburst maxsources 4/' /etc/chrony.conf
# Without a pool line in the stock configuration, chrony keeps its default time sources
chrony_pool=yes
grep -qx 'pool 2.pool.ntp.org iburst maxsources 4' /etc/chrony.conf || chrony_pool=no
systemctl disable --now systemd-timesyncd.service
systemctl enable --now chronyd.service
cp /usr/share/doc/chrony/examples/chrony.nm-dispatcher.onoffline \
    /etc/NetworkManager/dispatcher.d/20-chrony-onoffline.sh
chmod 700 /etc/NetworkManager/dispatcher.d/20-chrony-onoffline.sh

# Power management

if [ "$laptop" = yes ]; then
    pacman -S --needed ethtool smartmontools tlp tlp-rdw
    systemctl mask systemd-rfkill.service
    systemctl mask systemd-rfkill.socket
    cat > /etc/tlp.d/01-myconf.conf <<EOF
TLP_PROFILE_DEFAULT=PRF
DISK_DEVICES="$tlp_disk_devices"
DEVICES_TO_DISABLE_ON_STARTUP="bluetooth"
USB_EXCLUDE_PHONE=1
START_CHARGE_THRESH_BAT0=75
STOP_CHARGE_THRESH_BAT0=85
EOF
    systemctl enable --now tlp.service
fi

# Sound server

pacman -S --needed pipewire wireplumber pipewire-alsa pipewire-pulse pipewire-jack

# Bluetooth

pacman -S --needed bluez bluez-utils
systemctl enable --now bluetooth.service

# Printing

pacman -S --needed cups cups-pdf
systemctl enable --now cups.socket

# Backlight

pacman -S --needed brightnessctl

# Post-execution message

cat <<'EOF'
Done. The following sections of the post-installation guide are not covered by this script and
must still be done by hand:

- Kernel Parameters (in the boot stanza)
- Solid State Drive
- Privilege Elevation
- Create Unprivileged User
EOF
if [ "$chrony_pool" = no ]; then
    echo "Warning: the pool from the guide was not set in /etc/chrony.conf; check that file against the guide."
fi
