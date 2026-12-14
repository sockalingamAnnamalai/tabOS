# Changelog

## 0.5.0-dev (2026-12-13): updates from USB, screen-lock PIN

**Update tabOS** (home screen): installs a signed update file from a USB stick, keeping apps and files; the previous version stays in the boot menu. See docs/UPDATES.md.
- Builds of `main` export the system as `tabos-update-<version>.ociarchive` with a checksum file signed with Sigstore (GitHub's build identity, no stored key). The tablet copies the file, checks the signature came from this repository's build workflow and that the file matches the signed checksum, then runs `bootc switch`. (Signing the checksum rather than the 4 GB file: checking a signature on the file itself needs it all in memory.)
- Weekly build every Monday, bringing in Fedora's latest fixes.
- Builds only offer an image or update file when **every** test passes (the VM tests used to be allowed to fail).
- CI installs to an empty disk, boots it, installs the build's own update file from a second disk, restarts and checks the updated system.
- `tools/mac/copy-update.sh` copies an update download onto an ExFAT stick and checks the copy.

**Fixes:**
- **Updates did nothing after the first one**: the tablet copied every update file to the same path, and `bootc switch` to an unchanged path installs nothing ("Image specification is unchanged") while the app reported success. Each update file now gets its own path, and the update only reports success when a new version is really waiting for the restart. CI fails if bootc skips the update.
- Swipe up from the bottom edge (app switcher, home) works again. Fedora's Plasma Mobile 6.8.4 app switcher used QML that Fedora's Qt 6.12 refuses, so it never loaded; the build now fixes those three lines, and CI requires the switcher to load.
- Focus mode now actually changes priorities (a pattern bug meant no app was ever recognised). Confirmed in CI: front app 1000, app behind 1.
- The install and update apps no longer report "stopped unexpectedly" after a minute while still working.
- The update check fits in 4 GB of memory (the build signs the update's checksum file).
- Android's network security check runs once per Android start instead of every 30 minutes (the firewall rules are still re-checked every 3 minutes). Android still starts only when you open it.
- Wi-Fi reconnects after a restart without asking for the password again. Plasma Mobile saved Wi-Fi passwords in KDE Wallet, which stays locked because the tablet logs in without a password; tabOS now moves them into the system's own network settings (readable only by the system, Fedora's usual place).
- Android's network security check is faster and more reliable: blocked test connections wait 1 s instead of 3 s (about 20 of them run at each start); the check no longer fails when the tablet is busy and a test listener starts slowly; the first DNS lookup gets more time. The check no longer fails when Wi-Fi isn't connected yet (with no network, nothing can reach the firewall to be counted, which counted as a failure). If Android stops before the check can run, it says so instead of reporting a security failure. Diagnostics keep the details of the last failed check, even after a restart.
- Discover installs Flatpak apps from Flathub into your own account, with no password prompt. (Fedora's system-wide app sources asked for an admin password that tabOS deliberately doesn't have; they're now turned off, which can be undone.)

**YouTube and Plex in the dock:** a YouTube app (YouTube's own touch site for tablets in a Chromium window without browser bars, its own profile, video decoded by the graphics chip) and Plezy 2.26.0 (open-source, GPL-3.0, touch-friendly Plex client; the project's own RPM, pinned by checksum). The dock is now YouTube, Plezy, Firefox, Android, Settings; Files and Photos moved to the home page. Existing tablets get the new layout once (this replaces any changes made to the home screen). CI starts both apps and requires them to keep running.

**Shutdown:** a program that doesn't stop is now killed after 15 s (was 90 s each), and Android gets at most 15 s, so a stuck service can't keep the tablet running with the screen dark.

**Video:** Intel's HuC video firmware is loaded (boot option `i915.enable_guc=2`), so hardware video decoding in Linux apps works fully. Android apps decode video in software inside Android, so this doesn't change Android video.

**Speed:** the Balanced power profile runs at full speed while charging and saves battery when unplugged. KDE's unused mail/calendar database (Akonadi and its MariaDB server) is removed when nothing else needs it. Diagnostics now show the sound setup (devices, outputs, volume, warnings) and the power profile.

**Lighter:** KDE Connect is removed (not used; one less network service). The location agent and the X11 screen-sharing bridge no longer start at login. Diagnostics now include the last shutdown, Android crash reports, memory and graphics errors, and the biggest memory users.

**Screen-lock PIN** (Tools → Screen lock PIN): optional. With a PIN the tablet locks at start-up, on wake and after 5 minutes unused. Changing or removing it needs the current PIN. Without one there's no lock screen, as before.

**Other**
- Tablet diagnostics show the Secure Boot state, the bootc deployments, the update log and whether a PIN is set (never the PIN).
- Disk encryption was considered and left out by the owner's choice (nothing sensitive on the tablet).

## 0.4.0-dev (2026-12-12): Phase 2 starts: install to the tablet, focus mode

**Install to the tablet** (Phase 2; the Phase 1 "never touch the internal drive" rule is lifted for this, by the owner's decision)
- New **Install tabOS to this tablet** on the home screen: copies the running tabOS from the USB stick to the tablet's own storage, **erasing it**. It runs only when started by hand and confirmed by typing ERASE; only from a USB drive; only to built-in storage (never USB drives, memory cards or the running disk); not below 30% battery. Uses bootc (`image copy-to-storage`, `install to-disk`) and adds a "tabOS" firmware boot entry. See docs/INSTALL_TO_TABLET.md.
- The tablet account is now defined in the OS image itself, so an installed system has it too.
- CI installs every surface build to an empty disk in a virtual machine and boots that disk alone, checking the touch shell, tablet account, firewall and Android protection.

**Focus mode** (on by default; Tools → Focus mode)
- The app in front gets the highest processor and disk priority; apps behind it get the lowest, so they barely run while you use the front app. They are not frozen: music, the terminal and Android keep running, and closing apps from the switcher still works.

**Carried over from 0.3.2 (not released separately)**
- **The dock fits in portrait.** Each dock icon is one home-screen column wide, and portrait had 4 columns for 5 dock icons, so the last icon ran off the screen (seen on the Surface Go). Portrait now has 5 columns (landscape: 5 rows of 6).
- **Louder sound:** the volume can go up to 150% (status bar slider and volume keys). Above 100% the sound is boosted digitally and may distort at the very top.
- Tablet diagnostics include the sound chip's controls and levels, to find why the speakers are quiet.
- The CI test boot now also takes a portrait screenshot.

## 0.3.1-dev (2026-12-11): Android fixed, snappier, refreshed look

**Look**
- New default wallpaper "Aurora": soft light bands over a deep blue-violet sky (original, CC0; made by `tools/wallpaper/make-aurora.py`). "Dawn" stays available.
- A matching violet accent colour for buttons, switches and selections.
- Graphical boot screen (the Surface logo with a spinner) instead of scrolling text.
- Open apps use the whole screen (see Android below).

**Speed**
- Writes to the USB stick now go out in small pieces (at most 64 MB waiting), so apps no longer freeze while something big is saved, such as Android's first start.
- USB disks use the BFQ disk scheduler, which favours what you are doing over background writes.
- The manual-page index is no longer rebuilt at every boot (12 s of disk work in the CI VM).
- The modem service (the 64 GB Surface Go has no modem) and background printer discovery are off.
- Animations are half the default length, and the home screen uses a lighter wallpaper blur when folders open.

**Android and fixes**

- **Android's first start never finished** on 0.2 and 0.3.0. Waydroid pauses Android while no Android window is open, and the launcher waited with the window closed, so Android stayed paused ("Container: FROZEN"). The launcher now starts Android with its window open and reopens the window if Android gets paused anyway. Found and confirmed on the Surface Go: started from Konsole with the window open, Android finished starting.
- **Android apps now appear in the tablet's app list.** The app list read installed apps only when the home screen started, so a newly installed Android app (e.g. F-Droid) stayed hidden until a restart. A small watcher now waits until Waydroid has written the app's shortcut and icon, then refreshes the home screen once (the Android window is not affected). Found on the Surface Go; restarting the home screen by hand made F-Droid appear.
- **Apps use the whole screen.** The status bar and gesture handle stay on the home screen and hide while an app is open (they used to show as white strips over apps). Swipe down from the top edge for the status bar, up from the bottom edge for the app switcher. Switch back in Settings → Shell → Auto Hide Panels. Chosen on the Surface Go.
- Tablet diagnostics now include Waydroid's status and start-up log (no app data).
- `tools/mac/flash-usb.sh` can flash straight from the downloaded artifact .zip (no need to unpack 18 GB first).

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
