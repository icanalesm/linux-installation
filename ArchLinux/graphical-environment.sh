#!/bin/sh

# Set up the graphical environment following the graphical environment guide
# (graphical-environment.md). Run it as root after the post-installation script.
#
# The following sections of the guide are not covered by this script and must be done by hand:
#
# - Window Manager - dwm (build and install, and ~/.xinitrc)
# - Terminal Emulator - st (build and install)
#
# The script installs the dependencies needed to build them.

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

# Window manager (dwm) and terminal emulator (st): build dependencies only

pacman -S --needed libx11 libxft libxinerama

# Desktop notifications

pacman -S --needed libnotify dunst

# Volume control

pacman -S --needed pavucontrol

# Web browser

pacman -S --needed firefox

# PDF viewer

pacman -S --needed zathura zathura-pdf-mupdf zathura-ps zathura-djvu

# Image viewer

pacman -S --needed feh imagemagick

# Monitor colour calibration and screen colour temperature

pacman -S --needed xcalib redshift

# Post-execution message

cat <<'EOF'
Done. The following sections of the graphical environment guide are not covered by this script
and must still be done by hand:

- Window Manager - dwm (build and install, and ~/.xinitrc)
- Terminal Emulator - st (build and install)
EOF
