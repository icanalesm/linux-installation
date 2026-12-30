#!/bin/sh

# Set up the graphical environment following the graphical environment guide
# (graphical-environment.md). Run it as root after the post-installation script.
#
# The following sections of the guide are not covered by this script and must be done by hand:
#
# - Window Manager - dwm (my fork and the programs its configuration uses, following its README)
# - Desktop Layer - dwmui (following its README)
#
# The script installs the header files needed to build them.

set -eu

if [ "$(id -u)" -ne 0 ]; then
    echo "This script must be run as root." >&2
    exit 1
fi

# Display server (Xorg)

pacman -S --needed xorg-server xorg-xinit xorg-xrandr

# Touchpad: tap-to-click on, natural scrolling off

mkdir -p /etc/X11/xorg.conf.d
cat > /etc/X11/xorg.conf.d/30-touchpad.conf <<'EOF'
Section "InputClass"
	Identifier "touchpad"
	Driver "libinput"
	MatchIsTouchpad "on"
	Option "Tapping" "On"
	Option "NaturalScrolling" "Off"
EndSection
EOF

# Fonts

pacman -S --needed ttf-ibm-plex otf-font-awesome

# Desktop notifications

pacman -S --needed libnotify dunst

# Window manager (dwm): build dependencies only

pacman -S --needed libx11 libxft libxinerama

# Desktop layer (dwmui): build dependencies of the status bar (dwmblocks-async) only

pacman -S --needed xcb-util

# Post-execution message

cat <<'EOF'
Done. The following sections of the graphical environment guide are not covered by this script
and must still be done by hand:

- Window Manager - dwm (my fork and the programs its configuration uses, following its README)
- Desktop Layer - dwmui (following its README)
EOF
