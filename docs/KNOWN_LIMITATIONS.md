# Known limitations (Phase 1)

**Not done yet (not security that exists):**
- No verified boot.
- No disk encryption on the stick.
- No automatic updates or rollback.
- No admin account.

Anyone with the stick can read its contents.

**Delivery format**
- The deliverable is a USB **disk image** (`.img.xz`), not an ISO. Reasons are in ARCHITECTURE.md D2.
- It needs a 16 GB+ stick.

**Secure Boot**
- Only the `stock` variant boots with Secure Boot on.
- The `surface` variant needs Secure Boot off, which may trigger a one-time BitLocker recovery prompt in Windows.

**Hardware**
- Nothing is confirmed on the physical tablet yet.
- Cameras aren't a Phase 1 goal.
- Sleep drains more battery than Windows does.
- The Wi-Fi board-file workaround isn't packaged for Fedora 45.

**Android**
- No Google Play Services.
- No ARM translation, so many ARM-only apps won't run.
- Android gets IPv4 internet only.
- Casting and printing from Android apps are blocked by design.
- Android DNS goes through the tablet's resolver.
- The router's public-IP admin page can't be blocked automatically.
- The per-launch self-test runs through the **Android** icon only.

**Isolation threat model**
- Protects against Android apps.
- Does not protect against someone who already has root on the tablet.

**Build**
- The GitHub build has not run yet. Expect one or two fix rounds.
- Images larger than 2 GiB aren't attached to releases (use the workflow artifacts).
- The VM boot test reports results but doesn't block the build.

**Performance**
- Targets are set, but no numbers are measured yet.

**Ambient screen (0.2, experimental)**
- The automatic idle trigger relies on the compositor's idle notifications; if they are unavailable, open "Ambient screen" by hand.
- The Surface Go has an LCD, so a black screen saves power only through lower brightness. Battery impact is not measured yet.
- Weather requests send the chosen town's coordinates to Open-Meteo; headline requests contact the four news sites. Nothing else is sent.

## Home screen (0.3)

- The dock and first page are set once, at first login. Later changes you make on the home screen are kept. To get the default layout back, delete `~/.config/sgo/homescreen-v1` and log in again.
- The layout is designed for landscape. In portrait, Plasma Mobile rotates it, so the icons appear in columns on the right.
- The CI screenshot is taken at 1200×800, which is the Surface Go's 1800×1200 at 150% scaling. The scaling Plasma picks on the real tablet hasn't been measured yet.
- Android's first start never finished on 0.2 and 0.3.0: Android was paused while its window was closed (fixed in 0.3.1). Started with its window open, the first start finished on the Surface Go with a USB 2.0 stick; the exact time was not measured.
- The 0.3.1 speed changes (write limits, BFQ, fewer boot jobs) have not been measured on the tablet yet. BFQ applies to USB disks only, which the CI virtual machine does not use.
- During that first start Android may show "isn't responding" messages for its own system parts. Choosing Close (or Wait) is harmless; they come from the slow stick. Seen on 0.3.0 on the Surface Go with a USB 2.0 stick.

**Phase 2: installer and focus mode (0.4)**
- The installer has only been tested in a virtual machine. The first install on a real Surface Go is untested; keep the USB stick as the way back.
- Installing erases the tablet's own storage. FydeOS can only come back through FydeOS's own installer.
- Android apps and files on the USB stick are not copied to the installed system.
- Updates come from a signed update file on a USB stick (**Update tabOS**, docs/UPDATES.md); there is no automatic update. Security fixes only reach the tablet when you install an update: about once a month is a good habit.
- Checking an update's signature needs an internet connection.
- No automatic rollback: if an update misbehaves, pick the previous version in the boot menu yourself.
- No disk encryption (the owner keeps nothing sensitive on the tablet). Anyone with the tablet in hand can read its storage by starting another system. Adding encryption later means reinstalling.
- Screen-lock PIN (Tools → Screen lock PIN) is optional and off until set. A forgotten PIN means reinstalling. The lock screen keypad on the Surface Go is untested.
- Secure Boot: the surface kernel needs Secure Boot off. Tablet diagnostics now show its state.
- Focus mode lowers background apps' processor and disk priority; it does not freeze them, so they keep their memory. Android's container runs as a system service and is not affected. Disk priority only applies where the disk uses the BFQ scheduler (USB drives); on internal storage only the processor priority is guaranteed.
- Focus mode relies on apps being started as their own systemd units (Plasma does this for apps opened from the home screen). An app started from a terminal shares the terminal's priority.
