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
