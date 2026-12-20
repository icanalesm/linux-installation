#!/bin/sh

# Install and configure rEFInd as described in the installation and post-installation guides.
# Run in the chroot during the installation. The boot stanza and the efibootmgr entry are not
# created; follow the installation guide for those.

set -eu

# Directory and file name of rEFInd in the ESP (see the table in the installation guide)
refind_dir=
refind_efi=

# Check run parameters; nothing is changed unless all of them pass

if [ "$(id -u)" -ne 0 ]; then
    echo "This script must be run as root." >&2
    exit 1
fi

for var in refind_dir refind_efi; do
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
if ! mountpoint -q /esp; then
    fail "The ESP is not mounted on /esp."
fi
case "$refind_dir $refind_efi" in
    "/esp/EFI/refind refind_x64.efi" | "/esp/EFI/BOOT bootx64.efi") ;;
    *) fail "refind_dir and refind_efi must be one of the combinations listed in the installation guide." ;;
esac
if [ "$failed" = yes ]; then
    exit 1
fi

pacman -S --needed refind git

# Boot manager, sample configuration and icons. The sample configuration is only copied if there is
# no configuration yet, so that an existing boot stanza is kept
mkdir -p "$refind_dir"
cp /usr/share/refind/refind_x64.efi "$refind_dir/$refind_efi"
if [ ! -e "$refind_dir/refind.conf" ]; then
    cp /usr/share/refind/refind.conf-sample "$refind_dir/refind.conf"
fi
cp -r /usr/share/refind/icons "$refind_dir/"

# Script that copies the boot manager and its icons to the ESP after each update of the package
{
    cat <<'EOF'
#!/bin/sh
# Copy the rEFInd boot manager and its icons from the refind package to the ESP
set -e

EOF
    printf 'refind_dir=%s\nrefind_efi=%s\n' "$refind_dir" "$refind_efi"
    cat <<'EOF'

cp /usr/share/refind/refind_x64.efi "$refind_dir/$refind_efi"
cp -r /usr/share/refind/icons "$refind_dir/"
echo "$refind_dir/refind.conf was not updated; compare it with /usr/share/refind/refind.conf-sample for new options."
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
mkdir -p "$refind_dir/theme/icons"
cp "$tmp_dir/regular/icons/256-96/"* "$refind_dir/theme/icons/"
cp "$tmp_dir/regular-black/icons/256-96/bg.png" "$refind_dir/theme/icons/bg_black.png"
cp "$tmp_dir/regular-black/icons/256-96/selection-big.png" "$refind_dir/theme/icons/selection_black-big.png"
cp "$tmp_dir/regular-black/icons/256-96/selection-small.png" "$refind_dir/theme/icons/selection_black-small.png"

# Custom configuration
cat > "$refind_dir/myconf.conf" <<'EOF'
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
EOF

# Comment out the configuration values in refind.conf (outside of boot stanzas) and include
# myconf.conf
conf="$refind_dir/refind.conf"
awk '
    depth == 0 && /^[a-z_]+/ && !/^(menuentry|include)/ { $0 = "#" $0 }
    { print }
    /^[ \t]*#/ { next }
    /{/ { depth++ }
    /}/ { depth-- }
' "$conf" > "$conf.tmp"
mv "$conf.tmp" "$conf"
if ! grep -qx 'include myconf.conf' "$conf"; then
    printf '\ninclude myconf.conf\n' >> "$conf"
fi

echo "rEFInd is installed in $refind_dir. Add the boot stanza and, if needed, the efibootmgr entry (see the installation guide)."
