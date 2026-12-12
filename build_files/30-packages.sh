#!/usr/bin/bash
# Installs the tablet stack on top of Kinoite. Every package is required:
# the build fails rather than silently shipping without one.
source /tmp/sgo-build/lib.sh

PACKAGES=(
  plasma-mobile          # touch-first Plasma shell and session
  plasma-keyboard        # on-screen keyboard (KWin input method)
  iio-sensor-proxy       # accelerometer -> screen rotation
  waydroid               # Android container (images downloaded on first launch)
  thermald               # Intel thermal management
  cloud-utils-growpart   # first-boot growth of the USB root partition
  kdialog                # simple dialogs for Android setup / warnings
  nftables               # firewall tooling (also required by waydroid)
  python3                # self-test and helper scripts
  rsms-inter-fonts       # clean UI font (tablet look)
  papirus-icon-theme     # consistent, rounded app icons (tablet look)
  swayidle               # idle trigger for the ambient screen
  # Touch-friendly apps for the home screen (Kirigami apps made for phones and tablets)
  plasma-settings        # touch Settings app
  kclock                 # clock, alarms, timers
  kweather               # weather
  kalk                   # calculator
  koko                   # photos
  okular                 # PDF and document viewer (has a touch mode)
  elisa-player           # music
)

pkg_install "${PACKAGES[@]}"

# Fedora's Plasma Welcome tour is started by a KDE background service (not autostart)
# and covers the tablet home screen on first login. It needs no replacement.
log "Removing Plasma Welcome"
for p in plasma-welcome-fedora plasma-welcome; do
    if rpm -q "$p" >/dev/null 2>&1; then
        dnf -y remove "$p" || die "could not remove $p"
    fi
done
! rpm -q plasma-welcome >/dev/null 2>&1 || die "plasma-welcome still installed"
require_rpm plasma-workspace plasma-mobile
require_rpm plasma-mobile plasma-keyboard iio-sensor-proxy waydroid thermald \
            cloud-utils-growpart kdialog nftables python3 lxc dnsmasq \
            rsms-inter-fonts papirus-icon-theme swayidle \
            plasma-settings kclock kweather kalk koko okular elisa-player

[ -f /usr/share/wayland-sessions/plasma-mobile.desktop ] || die "Plasma Mobile session file missing"
command -v plasmawindowed >/dev/null || die "plasmawindowed missing (needed by the ambient screen)"
command -v plasma-apply-wallpaperimage >/dev/null || die "plasma-apply-wallpaperimage missing"
[ -f /usr/share/applications/org.kde.plasma.keyboard.desktop ] || die "plasma-keyboard desktop file missing"
[ -x /usr/lib/waydroid/data/scripts/waydroid-net.sh ] || [ -f /usr/lib/waydroid/data/scripts/waydroid-net.sh ] \
  || die "waydroid network script missing"
log "Package stack installed"
