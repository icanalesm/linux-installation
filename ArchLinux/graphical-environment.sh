#!/bin/sh

# Set up the graphical environment following the graphical environment guide
# (graphical-environment.md). Run it as root after the post-installation script.
#
# The following section of the guide is not covered by this script and must be done by hand:
#
# - Graphical Interface (dwmui and my fork of dwm, following their READMEs)
#
# The script installs the header files needed to build dwmblocks-async and dwm.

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

# Graphical interface: build dependencies of dwmblocks-async only

pacman -S --needed xcb-util

# Graphical interface: build dependencies of dwm only

pacman -S --needed libx11 libxft libxinerama

# Post-execution message

cat <<'EOF'
Done. The following section of the graphical environment guide is not covered by this script
and must still be done by hand:

- Graphical Interface (dwmui and my fork of dwm, following their READMEs)
EOF
