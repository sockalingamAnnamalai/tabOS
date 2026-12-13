# Test plan

Results are kept separate by where they were obtained. **Physical tests are only marked passed after you perform them on the tablet.**

## A. Automated build tests (CI; lab part also run locally)

| Test | Where | Result |
|---|---|---|
| Static checks (shellcheck, Python syntax, nftables dry run, permissions, secret scan) | Local Docker 2026-12-10 | **PASS** |
| Android isolation lab: 31 checks incl. self-test, tamper, fail-closed, recovery | Local Docker 2026-12-10 | **PASS (31/31)**, see `docs/evidence/` |
| Workflow file parses; actions pinned by SHA | Local | **PASS** |
| Image build, image checks, disk validation, checksums, manifest | GitHub Actions run 48676131764 (2026-12-11), both variants | **PASS** |

## B. Virtualized tests (CI VM: QEMU, UEFI/OVMF, 4 GB RAM)

| Test | Result |
|---|---|
| UEFI boot from the disk image | **PASS** (stock 7.3.8-300.fc45, surface 7.3.6-1.surface) |
| Autologin + Plasma shell running | **PASS**: user `tablet`, Wayland session, plasmashell + KWin running. Not yet confirmed visually that it is the *Mobile* shell |
| Firewall active, Android guard "PROTECTED" | **PASS** (binderfs is mounted later by Waydroid, so not present at boot; expected) |
| Idle RAM and boot time (VM numbers, not tablet numbers) | ~2.45–2.5 GB "used" of 3.9 GB about 90 s after boot, while startup was still finishing; not a settled idle figure. Boot time not captured yet. Only failed unit: `mcelog` on the surface variant (VM has no machine-check hardware) |

**Can't be validated in a VM:** touch, pen, rotation, Surface Wi-Fi and Bluetooth, battery, audio, suspend, thermals, Secure Boot on Surface firmware, and real Android app launch (Android isn't downloaded in CI).

## C. Physical Surface Go tests (Phase 1 results; the open ones carry over to Phase 2)

For each test, record **Actual result** and **Pass/Fail**. Open a terminal with **Konsole** from the app grid. "Diag" is the command to run if something fails.

| # | Test | Expected | Diag | If it fails | Actual | Pass/Fail |
|---|---|---|---|---|---|---|
| 1 | USB boot (Volume Down + Power) | Boot menu, then Plasma Mobile within ~60 s | — | Boot order in Surface UEFI; another port/stick; `surface` variant needs Secure Boot off | PASS 2026-12-11 (surface image, Secure Boot off; first Etcher write was corrupt, re-flashed with tools/mac/flash-usb.sh and verified)| PASS |
| 2 | Internal OS untouched | Unplug stick → the tablet's own OS (FydeOS on this tablet) boots normally | — | Boot order in Surface UEFI | | |
| 3 | Touchscreen | Taps and swipes accurate; multi-finger works | `grep Name /proc/bus/input/devices` | TROUBLESHOOTING → Touch | Taps and swipes accurate | PASS 2026-12-11 |
| 4 | Pen | Draws, pressure works (try a drawing app) | `libinput list-devices` | Try the other kernel variant | | |
| 5 | Wi-Fi | Networks listed, connects | `nmcli device; dmesg \| grep ath10k` | TROUBLESHOOTING → Wi-Fi | Connects to home Wi-Fi | PASS |
| 6 | Bluetooth | Finds and pairs a device | `bluetoothctl show` | `rfkill list` | | |
| 7 | Screen rotation | Rotates portrait ↔ landscape | `monitor-sensor` | TROUBLESHOOTING → Rotation | Rotates | PASS 2026-12-11 |
| 8 | Battery | Correct % and charging state | `upower -d` | Diagnostics | | |
| 9 | Audio | Sound plays, volume keys work | `wpctl status` | Diagnostics | Sound plays but is too quiet at full volume (0.3.1). 0.3.2 allows 150%; sound-chip levels not yet checked | PARTIAL |
| 10 | On-screen keyboard | Appears in text fields | — | TROUBLESHOOTING → Keyboard | Appears in text fields | PASS 2026-12-11 |
| 11 | Launcher, app grid, switching | Opens apps, switches smoothly | — | — | Works; apps sometimes hang (likely the USB 2.0 stick, not yet confirmed with `/proc/pressure/io`). Portrait: last dock icon ran off screen (fix in 0.3.2) | PARTIAL |
| 12 | Android first setup | Downloads, finishes with "DONE" | `cat /run/sgo/android-setup.status` | TROUBLESHOOTING → Android | Download finished, but the launcher crashed mid-download and later treated the half-installed state as installed (launcher bug, fix queued) | PARTIAL |
| 13 | Android app launch | Android UI and an app (e.g. F-Droid) open | `waydroid status` | Diagnostics | Android UI opens via `waydroid show-full-ui`; Android takes 3–5 min to finish starting on the USB 2.0 stick | PASS (slow) |
| 14 | Android internet | Web page loads in an Android browser | `cat /run/sgo/selftest.txt` | Check Wi-Fi | Websites load in the Android browser | PASS |
| 15 | **Android LAN isolation** | Self-test PASS. In an Android browser, `http://<router-IP>` (e.g. 192.168.1.1) **does not load**, while it does load in Firefox on the tablet | `cat /run/sgo/selftest.txt` | Never ignore: report it | Router admin page does NOT load in Android's browser, but does load in the tablet's own browser; Android internet works at the same time | **PASS 2026-12-11** |
| 16 | Self-test on demand | With Android open, run `systemctl start sgo-android-selftest.service` in Konsole, then `cat /run/sgo/selftest.txt` → first line PASS. (The fail-closed drill runs in CI; Phase 1 has no admin account to run it on the tablet.) | `sgo-android status` | — | FAIL: three false failures on the router's IPv6 link-local gateway (test bug, fixed in 67dc3e3); an earlier run failed because it started before Android had booted | FAIL (test bug) |
| 17 | Rules survive reboot | After reboot: **Android network security** shows PROTECTED | `/usr/libexec/sgo/sgo-android-guard status` | Restore protection | | |
| 18 | Suspend/resume | Power button sleeps and wakes; Wi-Fi returns | `journalctl -b -g suspend` | Disable SD reader in UEFI | | |
| 19 | Battery drain | Record % lost in 30 min idle, screen on | — | — | | |
| 20 | Thermals | Back not uncomfortably hot after 10 min use | `sensors` | — | | |
| 21 | Idle RAM | Record "used" 2 min after login | `free -m` | — | | |
| 22 | Boot time | Record seconds from Power to touch UI | `systemd-analyze` | — | | |

## D. Phase 2 (started 2026-12-12)

Phase 1 closed with tests 2, 4, 6, 8, 16-22 still open on the tablet; they carry over and should be run again on the **installed** system (results can differ from USB).

| # | Test | Expected | Diag | Actual | Pass/Fail |
|---|---|---|---|---|---|
| P1 | Installer in CI | Installs to an empty disk in a VM; that disk boots alone to the touch shell with the tablet user, firewall and Android guard | CI step "Installer test" | | |
| P2 | Install on the Surface Go | **Install tabOS to this tablet** finishes with "installed" | `/var/log/sgo-install.log` | | |
| P3 | Boots from internal storage | USB unplugged: tabOS starts; Tablet diagnostics show `ROOT=mmcblk0` | Tablet diagnostics, "storage and installer" | | |
| P4 | Speed on internal storage | Apps open without hanging; Android starts in a few minutes | `cat /proc/pressure/io` | | |
| P5 | Focus mode | The app in front stays smooth while another app works in the background; `sgo-focus status` shows the front app at cpu=1000 | `/usr/libexec/sgo/sgo-focus status` | | |
| P6 | USB stick still works | Plugging the stick in and booting from it still starts tabOS from the stick | — | | |
| P7 | Portrait dock | All 5 dock icons fit in portrait | — | | |
| P8 | Volume | Volume can go to 150%; louder than before | — | | |
| P9 | Update in CI | The installed VM installs the build's signed update file and restarts into it | CI step "Installer test", "UPDATE TEST PASSED" | | |
| P10 | Update on the tablet | **Update tabOS** with a stick holding a newer update file: installs, restarts into the new version, apps and Android still there | `/var/log/sgo-update.log` | | |
| P11 | Refuses a bad file | Rename any other big file to `tabos-update-9.9.9.ociarchive` with a copied `.ociarchive.sha256` and `.sigstore.json`: Update tabOS refuses it ("signature is not valid") | `/var/log/sgo-update.log` | | |
| P12 | Screen-lock PIN | Tools → Screen lock PIN → set a PIN. Restart: the tablet locks and the PIN (on-screen keypad) unlocks it. Sleep/wake also asks for it. Remove the PIN: no lock screen | — | | |
| P13 | Secure Boot state | Tablet diagnostics show "secure boot: on/off" | Tablet diagnostics | | |
