# Touch interface (Phase 1)

**Session:** Plasma Mobile 6.8 (Fedora package `plasma-mobile`), started automatically for user `tablet`. The standard Plasma Mobile look is used; the iOS-style redesign is Round 2.

| Required | Provided by | Notes |
|---|---|---|
| Launcher / app grid | Plasma Mobile homescreen (app drawer: swipe up) | |
| Gesture navigation | Plasma Mobile gesture mode, or the navigation bar | Switch in Settings → Shell |
| On-screen keyboard | `plasma-keyboard`, set as KWin's input method (`/etc/xdg/kwinrc`) | Appears when a text field is focused |
| Settings | Plasma Mobile settings app | |
| Wi-Fi, Bluetooth, battery, volume, brightness, rotation lock | Plasma Mobile quick settings (swipe down from the top) | |
| Screen rotation | iio-sensor-proxy + KWin auto-rotate | Portrait and landscape |
| App switching | Task switcher (swipe up and hold, or the nav bar) | |
| Window management | KWin, maximized-by-default mobile behavior | |

**Removed or quieted for the tablet:** the Discover update notifier and Plasma Welcome autostarts, Baloo file indexing, and Avahi.

**Also installed (from Kinoite):** Plasma desktop session (selectable at the login screen if needed), Konsole, Dolphin and Firefox.

**Added app icons:**
- **Android**
- **Android network security** (status, and a "Restore protection" action)
- **Tablet diagnostics**

Physical touch quality, rotation and keyboard behavior must be confirmed on the tablet (SURFACE_GO_TEST_PLAN.md). The CI VM test only confirms the Plasma shell starts.
