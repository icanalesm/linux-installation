#!/bin/sh

# Install and configure rEFInd as described in the installation and post-installation guides.
# Run in the chroot during the installation. The efibootmgr entry is not created; follow the
# installation guide for that.

set -eu

# Directory and file name of rEFInd in the ESP (see the table in the installation guide)
refind_dir=
refind_efi=
# Root partition, without /dev (e.g., nvme0n1p2)
devpart_root=

# Check run parameters; nothing is changed unless all of them pass

if [ "$(id -u)" -ne 0 ]; then
    echo "This script must be run as root." >&2
    exit 1
fi

for var in refind_dir refind_efi devpart_root; do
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
if mountpoint -q /esp; then
    esp_partuuid=$(blkid -s PARTUUID -o value "$(findmnt -no SOURCE /esp)" || true)
    if [ -z "$esp_partuuid" ]; then
        fail "PARTUUID of the ESP not found."
    fi
else
    fail "The ESP is not mounted on /esp."
fi
if ! cryptsetup isLuks "/dev/$devpart_root"; then
    fail "/dev/$devpart_root is not a LUKS partition."
fi
case "$refind_dir $refind_efi" in
    "EFI/refind refind_x64.efi" | "EFI/BOOT bootx64.efi") ;;
    *) fail "refind_dir and refind_efi must be one of the combinations listed in the installation guide." ;;
esac
if [ "$failed" = yes ]; then
    exit 1
fi

pacman -S --needed refind git

# Boot manager and icons
mkdir -p "/esp/$refind_dir"
cp /usr/share/refind/refind_x64.efi "/esp/$refind_dir/$refind_efi"
cp -r /usr/share/refind/icons "/esp/$refind_dir/"

# Script that copies the boot manager and its icons to the ESP after each update of the package
{
    cat <<'EOF'
#!/bin/sh
# Copy the rEFInd boot manager and its icons from the refind package to the ESP
set -e

EOF
    printf 'refind_dir=%s\nrefind_efi=%s\n' "/esp/$refind_dir" "$refind_efi"
    cat <<'EOF'

cp /usr/share/refind/refind_x64.efi "$refind_dir/$refind_efi"
cp -r /usr/share/refind/icons "$refind_dir/"
echo "Compare $refind_dir/refind.conf with /usr/share/refind/refind.conf-sample for potential new options."
EOF
} > /usr/local/bin/refind-update-esp
chmod 755 /usr/local/bin/refind-update-esp

# pacman hook that runs the script after each update of the package
mkdir -p /etc/pacman.d/hooks
cat > /etc/pacman.d/hooks/refind.hook <<'EOF'
[Trigger]
Operation = Upgrade
Type = Package
Target = refind

[Action]
Description = Updating rEFInd in the ESP...
When = PostTransaction
Exec = /usr/local/bin/refind-update-esp
EOF

# Themes
tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT
git clone --depth 1 https://github.com/bobafetthotmail/refind-theme-regular.git "$tmp_dir/regular"
git clone --depth 1 https://github.com/htower/refind-theme-regular-black.git "$tmp_dir/regular-black"
mkdir -p "/esp/$refind_dir/theme/icons"
cp "$tmp_dir/regular/icons/256-96/"* "/esp/$refind_dir/theme/icons/"
cp "$tmp_dir/regular-black/icons/256-96/bg.png" "/esp/$refind_dir/theme/icons/bg_black.png"
cp "$tmp_dir/regular-black/icons/256-96/selection-big.png" "/esp/$refind_dir/theme/icons/selection_black-big.png"
cp "$tmp_dir/regular-black/icons/256-96/selection-small.png" "/esp/$refind_dir/theme/icons/selection_black-small.png"

# Configuration, theme and boot stanza. An existing refind.conf is kept as refind.conf.bak
conf="/esp/$refind_dir/refind.conf"
if [ -e "$conf" ]; then
    mv "$conf" "$conf.bak"
    echo "The previous $conf was moved to $conf.bak."
fi
cat > "$conf" <<EOF
# Configuration
timeout 20
use_nvram false
hideui label,singleuser,hints
use_graphics_for linux,osx,windows
showtools shell,gdisk,memtest,mok_tool,apple_recovery,windows_recovery,about,hidden_tags,firmware,reboot,exit
scanfor manual,external

# Theme
icons_dir theme/icons
big_icon_size 128
small_icon_size 48
banner theme/icons/bg_black.png
selection_big theme/icons/selection_black-big.png
selection_small theme/icons/selection_black-small.png

menuentry "Arch Linux" {
    volume    "$esp_partuuid"
    icon      /$refind_dir/theme/icons/os_arch.png
    loader    /EFI/archlinux/vmlinuz-linux
    initrd    /EFI/archlinux/initramfs-linux.img
    options   "cryptdevice=UUID=$(blkid -s UUID -o value "/dev/$devpart_root"):cryptroot root=/dev/mapper/cryptroot"
}
EOF

echo "rEFInd is installed in /esp/$refind_dir. If needed, add the efibootmgr entry (see the installation guide)."
