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
  chromium               # engine for the YouTube app window (YouTube's own touch site, hardware video decoding)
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

# KDE Connect (phone link) is not used; removing it saves memory and a background
# service that listens on the network. Remove only its own packages.
log "Removing KDE Connect"
kc=$(rpm -qa --qf '%{NAME}\n' | grep -E '^(kdeconnectd|kde-connect.*|kdeconnect.*)$' || true)
if [ -n "$kc" ]; then
    before=$(rpm -qa | wc -l)
    # shellcheck disable=SC2086
    dnf -y remove $kc || die "could not remove KDE Connect"
    removed=$((before - $(rpm -qa | wc -l)))
    log "KDE Connect removed ($removed packages)"
    [ "$removed" -le 12 ] || die "removing KDE Connect took $removed packages with it; check dependencies"
fi
! rpm -qa | grep -qiE '^kde-?connect' || die "KDE Connect still installed"

# KDE's mail/calendar database (Akonadi with its own MariaDB server) is not used
# by any tablet app. Remove it only if no other installed package needs it.
log "Removing the unused mail/calendar database (Akonadi)"
pim=$(rpm -q --qf '%{NAME}\n' akonadi-server akonadi-server-mysql mariadb-server mariadb-backup \
        mariadb-gssapi-server mariadb-cracklib-password-check 2>/dev/null | grep -v 'not installed' || true)
if [ -n "$pim" ]; then
    # shellcheck disable=SC2086
    if why=$(rpm -e --test $pim 2>&1); then
        before=$(rpm -qa | wc -l)
        # shellcheck disable=SC2086
        dnf -y remove $pim || die "could not remove Akonadi"
        log "Akonadi removed ($((before - $(rpm -qa | wc -l))) packages)"
    else
        log "Akonadi kept: other packages need it: $(echo "$why" | head -n 3 | tr '\n' ' ')"
    fi
fi

# YouTube app: Chromium must be where the launcher expects it.
command -v chromium-browser >/dev/null || die "chromium-browser missing (YouTube app)"
ls /usr/share/icons/Papirus/*/apps/youtube.svg >/dev/null 2>&1 \
    || sed -i 's/^Icon=youtube$/Icon=multimedia-video-player/' /usr/share/applications/sgo-youtube.desktop

# Video: HuC firmware for the HD 615 (loaded via i915.enable_guc=2 in kargs.d).
ls /usr/lib/firmware/i915/kbl_huc* >/dev/null 2>&1 || die "Intel HuC video firmware (kbl_huc) missing"
# Speed: tuned's power profiles (full speed while charging, /etc/tuned/ppd.conf).
require_rpm tuned tuned-ppd

# Flatpak apps install into the tablet user's own account (no admin account exists,
# so system-wide installs could never be approved). Fedora's system-wide Flathub
# entry only made Discover ask for a password, so it goes; Flathub is added per
# user at login by sgo-first-login from the copy saved here.
log "Flatpak: per-user Flathub"
if rpm -q fedora-flathub-remote >/dev/null 2>&1; then
    dnf -y remove fedora-flathub-remote || die "could not remove fedora-flathub-remote"
fi
curl -fsSL --retry 3 -o /usr/share/sgo/flathub.flatpakrepo https://dl.flathub.org/repo/flathub.flatpakrepo \
    || die "could not download the Flathub repository file"
grep -qx 'Url=https://dl.flathub.org/repo/' /usr/share/sgo/flathub.flatpakrepo || die "Flathub file: unexpected Url"
grep -q '^GPGKey=.\{500,\}' /usr/share/sgo/flathub.flatpakrepo || die "Flathub file: no signing key"
chmod 0644 /usr/share/sgo/flathub.flatpakrepo
require_rpm plasma-workspace plasma-mobile
require_rpm plasma-mobile plasma-keyboard iio-sensor-proxy waydroid thermald \
            cloud-utils-growpart kdialog nftables python3 lxc dnsmasq \
            rsms-inter-fonts papirus-icon-theme swayidle \
            plasma-settings kclock kweather kalk koko okular elisa-player chromium

[ -f /usr/share/wayland-sessions/plasma-mobile.desktop ] || die "Plasma Mobile session file missing"
command -v plasmawindowed >/dev/null || die "plasmawindowed missing (needed by the ambient screen)"
command -v plasma-apply-wallpaperimage >/dev/null || die "plasma-apply-wallpaperimage missing"
[ -f /usr/share/applications/org.kde.plasma.keyboard.desktop ] || die "plasma-keyboard desktop file missing"
[ -x /usr/lib/waydroid/data/scripts/waydroid-net.sh ] || [ -f /usr/lib/waydroid/data/scripts/waydroid-net.sh ] \
  || die "waydroid network script missing"
# Signature checker for update files (Update tabOS): the official cosign
# release binary, pinned by its checksum, the same version the build signs with.
COSIGN_VERSION=v3.1.6
COSIGN_SHA256=318a99ade4156a0c4113aa983b46c0a0830fa7896a096c63121ee47b610a94c6
log "Installing cosign $COSIGN_VERSION (update signature checks)"
curl -fsSL --retry 3 -o /usr/libexec/sgo/cosign \
    "https://github.com/sigstore/cosign/releases/download/$COSIGN_VERSION/cosign-linux-amd64" \
    || die "could not download cosign"
echo "$COSIGN_SHA256  /usr/libexec/sgo/cosign" | sha256sum -c - || die "cosign checksum mismatch"
chmod 0755 /usr/libexec/sgo/cosign
# Plex: Plezy, an open-source (GPL-3.0) touch-friendly Plex client. Not in Fedora
# or Flathub; the project's own Linux RPM, pinned by version and checksum.
# It installs into /opt, which on this system lives in /var (not updated with
# the system), so it is moved to /usr/lib/plezy and /opt/plezy points there.
PLEZY_VERSION=2.26.0
PLEZY_SHA256=e47a397b8ea6fa704e113fda089d55597e71bf3bf1457f3d8f6f8944906162e9
log "Installing Plezy $PLEZY_VERSION (Plex)"
curl -fsSL --retry 3 -o /tmp/plezy.rpm \
    "https://github.com/edde746/plezy/releases/download/$PLEZY_VERSION/plezy-linux-x64.rpm" \
    || die "could not download Plezy"
echo "$PLEZY_SHA256  /tmp/plezy.rpm" | sha256sum -c - || die "Plezy checksum mismatch"
# /opt is a link to /var/opt, which does not exist yet while the image is built.
mkdir -p "$(readlink -f /opt)"
dnf -y install /tmp/plezy.rpm || die "could not install Plezy"
rm -f /tmp/plezy.rpm
src=$(readlink -f /opt)/plezy
[ -x "$src/plezy" ] || die "Plezy files not found in $src"
mv "$src" /usr/lib/plezy
[ -x /usr/lib/plezy/plezy ] && [ -f /usr/share/applications/com.edde746.plezy.desktop ] || die "Plezy install incomplete"

log "Package stack installed"
