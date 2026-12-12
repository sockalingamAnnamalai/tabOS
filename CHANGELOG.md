# Changelog

## 0.3.0-dev (2026-12-11): tablet experience

**Home screen (iPad-style)**
- Plasma Mobile's home screen used to start empty. It now opens with a dock (Firefox, Files, Photos, Android, Settings) on a translucent bar, and a first page of large icons: Clock, Weather, Calculator, Music, Documents, Text editor, Ambient screen, KDE Connect, Discover, and a Tools folder (Konsole, System Monitor, Tablet diagnostics, Android network security, Screenshot, Disk usage, Archives, full System Settings).
- Designed for landscape; it rotates to portrait. Double-tap an empty spot to lock (sleep) the screen.
- Font and icon choices are written to the user's own settings at first login, so the defaults Plasma Mobile generates can't override them.

**New touch apps**
- Settings (touch version), Clock (alarms, timers), Weather, Calculator, Photos, Documents (Okular), Music (Elisa).
- Desktop-only helpers (system info, KDE Connect helper entries) are hidden from the app list.
- Fedora's Welcome tour is removed. It was covering the home screen on first login (a KDE background service started it, so the earlier autostart switch-off had no effect). Plasma Mobile's own first-run wizard is skipped too.

**Android**
- First start no longer fails at 15 minutes. The launcher shows the minutes elapsed and asks every 15 minutes whether to keep waiting; Android keeps starting either way. It shows an error only if Android actually stopped.

**Flashing and storage**
- Each build publishes a block map; `tools/mac/flash-usb.sh` writes and verifies only the 6.5 GB of data instead of 17.9 GB.
- The system partition now grows to fill the USB stick on first boot (it was not growing before).

**Testing**
- The CI virtual machine now confirms that the touch shell is running and the dock was set up, and saves a screenshot of the home screen (1200×800, the Surface Go at 150%).

## 0.2.0-dev (2026-12-11): fixes from the first tablet test, tablet look, ambient screen

**Fixes (found on the real Surface Go)**
- Android launcher: no longer treats a half-finished download as installed; follows a download already in progress; restarts Android's container after a lockdown; waits until Android has finished booting (up to 15 min on slow sticks) before the security check; shows progress instead of a spinner; keeps Android running in the background so reopening is instant.
- Self-test: IPv6 link-local router gateways (`fe80::…`, used by most home routers) no longer cause false failures. Lab now includes such a router.
- Waydroid's own launcher icons are hidden (they skipped the security check).
- Fedora's third-party repository question no longer appears (it needs an admin account).
- No lock screen on wake by default (there is no password in Phase 1).

**Look and feel**
- Inter font, Papirus icons, quicker animations, original "Dawn" wallpaper, swipe-gesture navigation, battery percentage and date in the status bar, vibration off (the Go has no motor).

**Ambient screen (experimental)**
- New "Ambient screen" app: black and white clock, weather (Open-Meteo) and rotating world headlines (BBC, NPR, Al Jazeera, DW titles), lowered brightness, tap to close, tap the place to set your town.
- Opens automatically after 2 minutes idle on the charger (opt-in on battery). Battery use not yet measured.

## 0.1.0-dev (2026-12-10): Phase 1, first implementation

- **Architecture:** Fedora Kinoite 45 (pinned digest) as the base. Two kernel variants: linux-surface 7.3.x (key fingerprint verified) and stock Fedora. Output is a UEFI USB disk image, not an ISO (see ARCHITECTURE D2).
- **Touch UI:** Plasma Mobile with autologin, plasma-keyboard as the input method, iio-sensor-proxy for rotation. Background services trimmed (Baloo, Discover notifier, Plasma Welcome, Avahi, wait-online).
- **Android:** Waydroid preinstalled, with a first-launch flow (space check, official OTA download with retries, isolation check, self-test before showing Android).
- **Android network isolation:** host default-deny firewall (replaces firewalld), an isolation table, fail-closed policy routing, a guard with fingerprint verification, lockdown and recovery, and a self-test with counter-based proof and a leak detector.
- **Test lab:** network-namespace lab with 31 checks, all passing locally.
- **Performance:** zram (zstd, size = RAM), swappiness 150, page-cluster 0, thermald, journal caps, Android started on demand.
- **Safety:** internal eMMC/NVMe hidden from the desktop; first-boot partition growth only on USB disks; fwupd and automatic updates masked; no installer, SSH or admin account.
- **CI:** lint, isolation lab, image build ×2, in-image checks, bootc-image-builder, disk validation, UEFI VM boot report, xz + SHA256 + manifest, artifacts, tagged pre-releases.
- **Tools:** Windows hardware identification script and a Linux diagnostics collector.
