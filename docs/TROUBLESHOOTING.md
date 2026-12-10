# Using the tablet and troubleshooting

## First boot

1. Boot from the stick (BOOT_AND_USB.md). The first boot takes a little longer.
2. Plasma Mobile opens; you're logged in automatically. A short Plasma Mobile welcome may appear.
3. **Wi-Fi:** swipe down from the top → tap the Wi-Fi tile and hold → choose your network → enter the password.
4. **Bluetooth:** swipe down → tap and hold the Bluetooth tile → pair.

## Shut down or restart safely

Swipe down from the top → power icon → **Shut down** or **Restart**. Don't unplug the stick while the tablet is running.

## To return to Windows

Shut down, unplug the stick, and press Power.

## Collect diagnostics

Open **Tablet diagnostics** from the app grid. It saves a text file in your home folder (`sgo-diagnostics-…txt`). It contains system information only:
- no personal files, passwords or browser history;
- Wi-Fi network names are removed.

Look through it before sharing.

## Common problems

**Touch doesn't respond**
- Restart once.
- If it still fails, boot the other image variant (stock ↔ surface).
- Run **Tablet diagnostics** and check whether "input devices" lists a touchscreen.

**Screen doesn't rotate**
- Swipe down and check that **auto-rotate** isn't locked.
- In Konsole, run `monitor-sensor` and turn the tablet. If no orientation changes appear, collect diagnostics.

**On-screen keyboard doesn't appear**
- Settings → Keyboard → Virtual keyboard: choose "Plasma Keyboard". Then log out and in.

**Wi-Fi missing or unstable** (Qualcomm QCA6174, older Surface Go firmware)
- First check whether Windows Update installed recent Surface firmware.
- If it's still broken, collect diagnostics. The known fix (linux-surface wiki) is a board-file workaround, which we would add to the next build rather than having you edit system files.

**Android setup fails**
- Check Wi-Fi and free space, then open **Android** again. Setup resumes and retries automatically.
- Details: `cat /run/sgo/android-setup.status`, and `journalctl -u sgo-android-setup` in Konsole.

**"Android's network has been switched off for your safety"**
- Open **Android network security**, tap and hold → **Restore protection**, then open Android again. Android only opens once the security check passes.
- If it keeps happening, restart the tablet, then collect diagnostics and report it.

**Check Android network security status**
- Open **Android network security**. "PROTECTED" means Android can reach the internet only.
- The last self-test result is in `/run/sgo/selftest.txt`.

**Install an Android app from an APK file**
- In Konsole, run `waydroid app install ~/Downloads/app.apk` while Android is running.

**Recovery if the system misbehaves**
- Restart.
- If the stick is in a bad state, re-flash it with balenaEtcher. This erases Android and settings on the stick only; Windows is never affected.
