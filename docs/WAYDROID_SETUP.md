# Android (Waydroid)

Waydroid runs a real Android system (LineageOS-based, **no Google apps**) in a container that shares the tablet's kernel. Android apps appear as their own windows and in the app grid.

## First launch (tap the "Android" icon)

1. **Already set up?** If yes, it skips straight to step 6.
2. **Confirm the download.** You're asked to confirm a ~1 GB download, which needs 4 GB of free space.
3. **Download.** `sgo-android-setup.service` (root, started through a narrow polkit rule):
   - checks free space,
   - downloads Android from the **official Waydroid OTA channels** (`https://ota.waydro.id/system`, `…/vendor`, type `VANILLA`),
   - retries up to 3 times, clearing partial downloads each time.
4. **Check isolation.** Network isolation is verified. If it isn't intact, Android isn't started.
5. **Start the container.** The Android container starts, gated by the isolation guard.
6. **Start the session.** The Android session starts, with multi-window mode on.
7. **Security self-test.** The network isolation self-test runs (see ANDROID_NETWORK_SECURITY.md). **Android only opens if it passes.** Otherwise Android is stopped and a warning explains what to do.

Progress and errors are shown in plain-language dialogs. The exact image version used is shown at the end of setup and recorded in `/var/lib/waydroid/waydroid.cfg`.

## Installing apps

There's no Google Play. Options:
- Download **F-Droid** (f-droid.org) in the Android browser and install apps from it.
- Install an APK file: `waydroid app install file.apk`. This needs a terminal; see TROUBLESHOOTING.md.

Apps that require Google Play Services won't work. Many ARM-only apps won't run either, because Phase 1 adds no ARM translation layer.

## Memory

Android isn't started at boot. It uses roughly 0.8–1.5 GB while open. Close it from the app switcher, or run `waydroid session stop`.
