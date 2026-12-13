#!/usr/bin/bash
# Runs INSIDE the built image (podman run). Verifies what the build promises.
set -uo pipefail
fails=0
pass() { echo "  [PASS] $*"; }
fail() { echo "  [FAIL] $*"; fails=$((fails+1)); }
chk() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then pass "$d"; else fail "$d"; fi; }

flavor=$(. /usr/share/sgo/version && echo "$SGO_KERNEL_FLAVOR")
echo "== Image checks (kernel flavor: $flavor)"
for p in plasma-mobile plasma-keyboard waydroid lxc dnsmasq nftables iio-sensor-proxy thermald kdialog cloud-utils-growpart libwacom-surface; do
    chk "package $p installed" rpm -q "$p"
done
if [ "$flavor" = surface ]; then
    chk "linux-surface kernel installed" rpm -q kernel-surface
    chk "stock kernel removed" bash -c '! rpm -q kernel-core'
else
    chk "Fedora stock kernel installed" rpm -q kernel-core
fi
n=$(ls /usr/lib/modules | wc -l); [ "$n" -eq 1 ] && pass "exactly one kernel" || fail "found $n kernels"
k=$(ls /usr/lib/modules | head -n1)
chk "vmlinuz present" test -s /usr/lib/modules/$k/vmlinuz
chk "initramfs present" test -s /usr/lib/modules/$k/initramfs.img
cfg=/usr/lib/modules/$k/config
chk "kernel: binder IPC (C or Rust)" grep -Eq '^CONFIG_ANDROID_BINDER_IPC(_RUST)?=y' "$cfg"
# Kernel 7.x removed CONFIG_ANDROID_BINDERFS: the Rust binder driver always
# includes binderfs. Older kernels need the explicit option.
chk "kernel: binderfs" sh -c "grep -q '^CONFIG_ANDROID_BINDERFS=y' '$cfg' || { grep -q '^CONFIG_ANDROID_BINDER_IPC_RUST=y' '$cfg' && ! grep -q 'CONFIG_ANDROID_BINDERFS' '$cfg'; }"
chk "kernel: nftables" grep -Eq '^CONFIG_NF_TABLES=(y|m)' "$cfg"
chk "kernel: zram" grep -Eq '^CONFIG_ZRAM=(y|m)' "$cfg"
chk "kernel: zstd" grep -Eq '^CONFIG_CRYPTO_ZSTD=(y|m)' "$cfg"
chk "kernel: Atheros ath10k (Surface Go Wi-Fi)" grep -Eq '^CONFIG_ATH10K_PCI=(y|m)' "$cfg"
chk "kernel: I2C HID (touch/pen)" grep -Eq '^CONFIG_I2C_HID_ACPI=(y|m)' "$cfg"
chk "kernel: HID multitouch" grep -Eq '^CONFIG_HID_MULTITOUCH=(y|m)' "$cfg"
chk "kernel: HID sensor accelerometer (rotation)" grep -Eq '^CONFIG_HID_SENSOR_ACCEL_3D=(y|m)' "$cfg"
chk "kernel: Intel graphics i915" grep -Eq '^CONFIG_DRM_I915=(y|m)' "$cfg"
chk "kernel: Surface GPE (lid/suspend)" grep -Eq '^CONFIG_SURFACE_GPE=(y|m)' "$cfg"
chk "ath10k QCA6174 firmware present" bash -c 'ls /usr/lib/firmware/ath10k/QCA6174/hw3.0/ | grep -q firmware'
chk "Plasma Mobile session" test -f /usr/share/wayland-sessions/plasma-mobile.desktop
chk "autologin configured" bash -c 'grep -q "Session=plasma-mobile.desktop" /etc/sddm.conf.d/50-sgo-autologin.conf /etc/plasmalogin.conf.d/50-sgo-autologin.conf'
chk "on-screen keyboard configured" grep -q org.kde.plasma.keyboard.desktop /etc/xdg/kwinrc
for u in sgo-firewall.service sgo-android-guard.service sgo-grow-usb.service thermald.service; do
    chk "$u enabled" bash -c "systemctl is-enabled $u | grep -q enabled"
done
for u in firewalld.service waydroid-container.service; do
    chk "$u not enabled at boot" bash -c "! systemctl is-enabled $u 2>/dev/null | grep -qx enabled"
done
for u in bootc-fetch-apply-updates.timer rpm-ostreed-automatic.timer fwupd.service plasma-setup.service; do
    chk "$u masked or absent" bash -c "s=\$(systemctl is-enabled $u 2>&1); [ \"\$s\" = masked ] || ! systemctl cat $u"
done
chk "waydroid container gated by guard" grep -q 'sgo-android-guard verify' /usr/lib/systemd/system/waydroid-container.service.d/50-sgo-guard.conf
chk "firewall file present" test -s /usr/share/sgo/firewall/sgo.nft
chk "selftest compiles" python3 -m py_compile /usr/libexec/sgo/sgo-android-selftest
chk "internal disks hidden from desktop" test -f /usr/lib/udev/rules.d/60-sgo-hide-internal-disks.rules
chk "zram configured (zstd)" grep -q 'compression-algorithm = zstd' /etc/systemd/zram-generator.conf
chk "no installer (anaconda) in image" bash -c '! rpm -q anaconda-core'
chk "tabOS installer present (manual, Phase 2)" test -x /usr/bin/sgo-install
chk "installer refuses unless running from USB" grep -q 'ROOT_TRAN:-}" != usb' /usr/libexec/sgo/sgo-install-root
chk "installer CI override needs a virtual machine" grep -q 'SGO_INSTALL_CI:-}" = 1 \] && systemd-detect-virt -q --vm' /usr/libexec/sgo/sgo-install-root
chk "installer service is not enabled at boot" bash -c '! ls /etc/systemd/system/*.wants/sgo-install@* 2>/dev/null | grep -q .'
chk "tablet account defined for installed systems" grep -q '^u tablet 1000' /usr/lib/sysusers.d/sgo-tablet.conf
chk "bootc can copy and install the running system" bash -c 'bootc image copy-to-storage --help >/dev/null && bootc install to-disk --help | grep -q -- --source-imgref'
chk "focus mode KWin script installed and on" bash -c 'test -f /usr/share/kwin/scripts/sgo-focus/contents/code/main.js && grep -qx "sgo-focusEnabled=true" /etc/xdg/kwinrc'
chk "user session may set disk and processor priorities (focus mode)" grep -q "^Delegate=.*io" /usr/lib/systemd/system/user@.service.d/50-sgo-focus.conf
chk "no SSH server enabled" bash -c '! systemctl is-enabled sshd.service 2>/dev/null | grep -qx enabled'
chk "Waydroid's own launcher hidden" grep -qx 'NoDisplay=true' /usr/share/applications/Waydroid.desktop
chk "lock screen off until a PIN is set" grep -qx 'LockOnResume=false' /etc/xdg/kscreenlockerrc
chk "PIN app and helper present" bash -c 'test -x /usr/bin/sgo-pin && test -x /usr/libexec/sgo/sgo-pin-root && test -x /usr/libexec/sgo/sgo-lock-on-start'
chk "PIN check tool present (unix_chkpwd)" test -x /usr/sbin/unix_chkpwd
chk "pkexec present (PIN app)" bash -c 'command -v pkexec >/dev/null'
chk "update app and helper present" bash -c 'test -x /usr/bin/sgo-update && test -x /usr/libexec/sgo/sgo-update-root'
chk "signature checker (cosign) works" bash -c '/usr/libexec/sgo/cosign version >/dev/null 2>&1'
chk "updates accepted only from this repository's build" grep -qF 'github\.com/sockalingamAnnamalai/tabOS/\.github/workflows/build\.yml@refs/' /usr/libexec/sgo/sgo-update-root
chk "bootc can switch to an update file" bash -c 'bootc switch --help | grep -q -- --transport'
chk "automatic bootc updates masked" bash -c '[ "$(systemctl is-enabled bootc-fetch-apply-updates.timer 2>&1)" = masked ] || ! systemctl cat bootc-fetch-apply-updates.timer >/dev/null 2>&1'
chk "ambient screen installed" test -f /usr/share/plasma/plasmoids/org.sgo.ambient/contents/ui/main.qml
chk "ambient launcher executable" test -x /usr/bin/sgo-ambient
chk "tablet font and icons installed" bash -c 'rpm -q rsms-inter-fonts papirus-icon-theme >/dev/null'
chk "wallpaper installed" test -f /usr/share/wallpapers/SGO-Dawn/contents/images/1800x1200.svg
chk "Aurora wallpaper installed (default)" test -s /usr/share/wallpapers/SGO-Aurora/contents/images/1800x1200.png
chk "graphical boot screen (quiet boot)" grep -q '"quiet"' /usr/lib/bootc/kargs.d/10-sgo-splash.toml
chk "write limits for slow USB sticks" grep -q '^vm.dirty_bytes' /usr/lib/sysctl.d/60-sgo-storage.conf
chk "BFQ scheduler rule for USB disks" grep -q bfq /usr/lib/udev/rules.d/60-sgo-usb-iosched.rules
chk "man-page index not rebuilt at boot" bash -c '! systemctl cat fedora-atomic-desktop-mandb-update.service >/dev/null 2>&1 || [ "$(systemctl is-enabled fedora-atomic-desktop-mandb-update.service 2>&1)" = masked ]'
chk "modem service off (no modem)" bash -c '! systemctl is-enabled ModemManager.service 2>/dev/null | grep -qx enabled'
chk "android launcher waits for boot" grep -q 'sys.boot_completed' /usr/bin/sgo-android
chk "android launcher never gives up while Android is starting" grep -q 'Keep waiting' /usr/bin/sgo-android
chk "touch apps installed" bash -c 'rpm -q plasma-settings kclock kweather kalk koko okular elisa-player >/dev/null'
chk "home screen layout valid" bash -c '/usr/libexec/sgo/sgo-homescreen-js /usr/share/sgo/homescreen.json | grep -q sgo-folio-configured'
chk "Plasma Mobile first-run wizard skipped" grep -qx 'wizardRun=true' /etc/xdg/plasmamobilerc
chk "volume can go above 100%" grep -qx 'RaiseMaximumVolume=true' /etc/xdg/plasmaparc
chk "home screen has 5 columns in portrait (dock fits)" grep -q '"landscape_rows": 5' /usr/share/sgo/homescreen.json
chk "apps use the whole screen (panels auto-hide)" grep -qx 'autoHidePanelsEnabled=true' /etc/xdg/plasmamobilerc
chk "Plasma Welcome tour removed" bash -c '! rpm -q plasma-welcome >/dev/null 2>&1'
chk "first-login setup executable" test -x /usr/libexec/sgo/sgo-first-login
chk "Android app list watcher enabled" test -L /etc/systemd/user/default.target.wants/sgo-android-apps.path
chk "Android launcher opens the window while starting" grep -q "show-full-ui >/dev/null" /usr/bin/sgo-android
chk "no secrets/keys baked in" bash -c '! ls /etc/ssh/ssh_host_*key 2>/dev/null | grep -q .'
echo "== Image size: $(du -sxh / 2>/dev/null | cut -f1) (uncompressed root)"
[ "$fails" -eq 0 ] && echo "IMAGE CHECKS: ALL PASSED" || echo "IMAGE CHECKS: $fails FAILED"
[ "$fails" -eq 0 ]
