#!/usr/bin/bash
# System configuration: services, safety, version stamp.
source /tmp/sgo-build/lib.sh
version="${1:?}" flavor="${2:?}" gitsha="${3:-unknown}"

log "Checking our scripts parse"
for f in /usr/libexec/sgo/sgo-android-guard /usr/libexec/sgo/sgo-android-setup /usr/libexec/sgo/sgo-grow-usb \
         /usr/libexec/sgo/sgo-vm-report /usr/libexec/sgo/sgo-first-login /usr/libexec/sgo/sgo-android-apps /usr/libexec/sgo/sgo-diagnostics-root \
         /usr/libexec/sgo/sgo-install-root /usr/libexec/sgo/sgo-install-disks /usr/libexec/sgo/sgo-focus /usr/libexec/sgo/sgo-update-root /usr/libexec/sgo/sgo-pin-root /usr/libexec/sgo/sgo-lock-on-start /usr/libexec/sgo/sgo-wifi-keep /usr/libexec/sgo/sgo-android-warm /usr/bin/sgo-update /usr/bin/sgo-pin /usr/bin/sgo-install /usr/bin/sgo-focus-mode /usr/bin/sgo-android /usr/bin/sgo-diagnostics; do
    bash -n "$f" || die "syntax error in $f"
done
python3 -m py_compile /usr/libexec/sgo/sgo-android-selftest || die "syntax error in selftest"
python3 -m py_compile /usr/libexec/sgo/sgo-homescreen-js || die "syntax error in sgo-homescreen-js"
rm -rf /usr/libexec/sgo/__pycache__

log "Display manager"
if [ -f /usr/lib/systemd/system/plasmalogin.service ] && systemctl is-enabled plasmalogin.service >/dev/null 2>&1; then
    log "Kinoite uses Plasma Login Manager"
elif systemctl is-enabled sddm.service >/dev/null 2>&1; then
    log "Kinoite uses SDDM"
else
    die "no supported display manager (plasmalogin or sddm) is enabled in the base image"
fi

log "Services"
systemctl enable sgo-firewall.service sgo-android-guard.service sgo-grow-usb.service sgo-vm-report.service thermald.service sgo-flatpak-tidy.service
# Fedora's boot service adds system-wide Flatpak sources; installing from them needs
# an admin password that tabOS does not have. Apps come from per-user Flathub instead.
systemctl mask flatpak-add-fedora-repos.service >/dev/null 2>&1 && log "masked flatpak-add-fedora-repos.service"
systemctl --global enable sgo-android-alert.path sgo-android-apps.path sgo-wifi-keep.timer sgo-android-warm.service
# ModemManager: the Surface Go 64 GB has no mobile modem. cups-browsed: hunts for
# network printers in the background (printing still works when set up by hand).
for u in firewalld.service NetworkManager-wait-online.service avahi-daemon.service avahi-daemon.socket sshd.service waydroid-container.service \
         ModemManager.service cups-browsed.service; do
    if systemctl cat "$u" >/dev/null 2>&1; then systemctl disable "$u" 2>/dev/null || true; log "disabled $u"; fi
done
# No automatic OS updates: updates come only from signed files through the
# "Update tabOS" app (bootc's timer would reboot unexpectedly). No firmware
# updates either (UEFI capsules could touch internal storage).
for u in bootc-fetch-apply-updates.timer bootc-fetch-apply-updates.service rpm-ostreed-automatic.timer \
         fwupd.service fwupd-refresh.timer fwupd-refresh.service; do
    systemctl mask "$u" >/dev/null 2>&1 && log "masked $u"
done
# KDE's first-run wizard (plasma-setup) would replace the touch session with an
# account-creation wizard and create an admin user. Phase 1 uses the
# preconfigured "tablet" user instead.
systemctl mask plasma-setup.service >/dev/null 2>&1 && log "masked plasma-setup.service"
# The firmware (EFI) partition is mounted by the boot-loader updater only when
# needed; systemd's automatic /efi mount fails on installed systems (no /efi
# folder on the read-only system) and showed up as a failed unit.
systemctl mask efi.automount >/dev/null 2>&1 && log "masked efi.automount"
# Speed: rebuilding the manual-page index took 12 s of disk work at every boot
# (measured in the CI VM); it is slow on a USB stick and nobody reads man pages here.
for u in fedora-atomic-desktop-mandb-update.service man-db-cache-update.service man-db-restart-cache-update.service; do
    systemctl cat "$u" >/dev/null 2>&1 && systemctl mask "$u" >/dev/null 2>&1 && log "masked $u"
done

log "Tablet UX: hide duplicate launchers and first-run prompts"
# Waydroid's own launchers bypass the security check in "Android"; keep only ours.
for f in /usr/share/applications/Waydroid.desktop /usr/share/applications/waydroid.market.desktop; do
    if [ -f "$f" ]; then
        sed -i '/^NoDisplay=/d' "$f"
        sed -i '0,/^\[Desktop Entry\]/s//[Desktop Entry]\nNoDisplay=true/' "$f"
        log "hidden $(basename "$f")"
    fi
done
# Desktop-only helpers that make no sense on a touch tablet stay installed but out of the app list.
for f in org.kde.kinfocenter.desktop org.kde.kdeconnect.sms.desktop org.kde.kdeconnect.nonplasma.desktop \
         org.kde.kdeconnect_open.desktop org.kde.kdeconnect.handler.desktop; do
    f=/usr/share/applications/$f
    [ -f "$f" ] || continue
    sed -i '/^NoDisplay=/d' "$f"
    sed -i '0,/^\[Desktop Entry\]/s//[Desktop Entry]\nNoDisplay=true/' "$f"
    log "hidden $(basename "$f")"
done

log "Speed: background programs a tablet without GPS or X11 screen sharing doesn't need"
# Location agent (no GPS; Wi-Fi location services are gone) and the X11
# screen-sharing bridge each cost memory and start-up time. Installed, not started.
for f in /etc/xdg/autostart/geoclue-demo-agent.desktop /etc/xdg/autostart/org.kde.xwaylandvideobridge.desktop; do
    if [ -f "$f" ]; then
        sed -i '/^Hidden=/d' "$f"; echo "Hidden=true" >> "$f"; log "not started at login: $(basename "$f")"
    else
        log "(not present: $(basename "$f"))"
    fi
done

log "Tablet UX: home screen layout"
/usr/libexec/sgo/sgo-homescreen-js /usr/share/sgo/homescreen.json >/dev/null || die "home screen layout is invalid"
python3 - <<'EOPY' || die "home screen lists an app that is not installed"
import json, os, sys
cfg = json.load(open("/usr/share/sgo/homescreen.json"))
ids = list(cfg["dock"])
for item in cfg["page"]:
    ids += item.get("apps", []) or [item["app"]]
missing = [i for i in ids if not os.path.exists("/usr/share/applications/" + i)]
for i in missing:
    print("missing desktop file:", i)
sys.exit(1 if missing else 0)
EOPY
log "home screen: all $(python3 -c 'import json;c=json.load(open("/usr/share/sgo/homescreen.json"));print(len(c["dock"])+len(c["page"]))') entries present"

log "Tablet UX: app switcher (swipe up from the bottom edge)"
# Fedora's Qt refuses typed parameters with defaults in plasma-mobile's app
# switcher, so it never loads (see qml-default-params.py). Fix those lines.
ts=/usr/share/kwin/effects/mobiletaskswitcher
[ -d "$ts" ] || die "Plasma Mobile app switcher ($ts) is missing"
python3 /tmp/sgo-build/qml-default-params.py "$ts" || die "could not fix the app switcher"
if grep -rqE 'function [A-Za-z_]+\([^)]*[A-Za-z_]+ *: *[A-Za-z_.<>]+ *[,)][^{]*=' "$ts"; then
    die "app switcher still has typed parameters with defaults"
fi

# Record "no" for Fedora's third-party repository question (needs admin; Phase 1 has none).
if command -v fedora-third-party >/dev/null; then
    fedora-third-party disable >/dev/null 2>&1 && log "third-party repositories: disabled (no prompt)" || true
fi

log "Version stamp"
install -d /usr/share/sgo
cat > /usr/share/sgo/version <<EOV
SGO_VERSION=$version
SGO_KERNEL_FLAVOR=$flavor
SGO_GIT_SHA=$gitsha
SGO_KERNEL=$(ls /usr/lib/modules)
EOV
