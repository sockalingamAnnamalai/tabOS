# Test plan

Results are kept separate by where they were obtained. **Physical tests are only marked passed after you perform them on the tablet.**

## A. Automated build tests (CI; lab part also run locally)

| Test | Where | Result |
|---|---|---|
| Static checks (shellcheck, Python syntax, nftables dry run, permissions, secret scan) | Local Docker 2026-12-10 | **PASS** |
| Android isolation lab: 31 checks incl. self-test, tamper, fail-closed, recovery | Local Docker 2026-12-10 | **PASS (31/31)**, see `docs/evidence/` |
| Workflow file parses; actions pinned by SHA | Local | **PASS** |
| Image build, image checks, disk validation, checksums, manifest | GitHub Actions | **Pending first run** |

## B. Virtualized tests (CI VM: QEMU, UEFI/OVMF, 4 GB RAM)

| Test | Result |
|---|---|
| UEFI boot from the disk image | Pending |
| Autologin + Plasma Mobile shell running | Pending |
| Firewall active, Android guard "PROTECTED", binderfs present | Pending |
| Idle RAM and boot time (VM numbers, not tablet numbers) | Pending |

**Can't be validated in a VM:** touch, pen, rotation, Surface Wi-Fi and Bluetooth, battery, audio, suspend, thermals, Secure Boot on Surface firmware, and real Android app launch (Android isn't downloaded in CI).

## C. Physical Surface Go tests (fill in)

For each test, record **Actual result** and **Pass/Fail**. Open a terminal with **Konsole** from the app grid. "Diag" is the command to run if something fails.

| # | Test | Expected | Diag | If it fails | Actual | Pass/Fail |
|---|---|---|---|---|---|---|
| 1 | USB boot (Volume Down + Power) | Boot menu, then Plasma Mobile within ~60 s | — | Boot order in Surface UEFI; another port/stick; `surface` variant needs Secure Boot off | | |
| 2 | Windows untouched | Unplug stick → Windows boots normally | — | Enter BitLocker recovery key if asked | | |
| 3 | Touchscreen | Taps and swipes accurate; multi-finger works | `grep Name /proc/bus/input/devices` | TROUBLESHOOTING → Touch | | |
| 4 | Pen | Draws, pressure works (try a drawing app) | `libinput list-devices` | Try the other kernel variant | | |
| 5 | Wi-Fi | Networks listed, connects | `nmcli device; dmesg \| grep ath10k` | TROUBLESHOOTING → Wi-Fi | | |
| 6 | Bluetooth | Finds and pairs a device | `bluetoothctl show` | `rfkill list` | | |
| 7 | Screen rotation | Rotates portrait ↔ landscape | `monitor-sensor` | TROUBLESHOOTING → Rotation | | |
| 8 | Battery | Correct % and charging state | `upower -d` | Diagnostics | | |
| 9 | Audio | Sound plays, volume keys work | `wpctl status` | Diagnostics | | |
| 10 | On-screen keyboard | Appears in text fields | — | TROUBLESHOOTING → Keyboard | | |
| 11 | Launcher, app grid, switching | Opens apps, switches smoothly | — | — | | |
| 12 | Android first setup | Downloads, finishes with "DONE" | `cat /run/sgo/android-setup.status` | TROUBLESHOOTING → Android | | |
| 13 | Android app launch | Android UI and an app (e.g. F-Droid) open | `waydroid status` | Diagnostics | | |
| 14 | Android internet | Web page loads in an Android browser | `cat /run/sgo/selftest.txt` | Check Wi-Fi | | |
| 15 | **Android LAN isolation** | Self-test PASS. In an Android browser, `http://<router-IP>` (e.g. 192.168.1.1) **does not load**, while it does load in Firefox on the tablet | `cat /run/sgo/selftest.txt` | Never ignore: report it | | |
| 16 | Self-test on demand | With Android open, run `systemctl start sgo-android-selftest.service` in Konsole, then `cat /run/sgo/selftest.txt` → first line PASS. (The fail-closed drill runs in CI; Phase 1 has no admin account to run it on the tablet.) | `sgo-android status` | — | | |
| 17 | Rules survive reboot | After reboot: **Android network security** shows PROTECTED | `/usr/libexec/sgo/sgo-android-guard status` | Restore protection | | |
| 18 | Suspend/resume | Power button sleeps and wakes; Wi-Fi returns | `journalctl -b -g suspend` | Disable SD reader in UEFI | | |
| 19 | Battery drain | Record % lost in 30 min idle, screen on | — | — | | |
| 20 | Thermals | Back not uncomfortably hot after 10 min use | `sensors` | — | | |
| 21 | Idle RAM | Record "used" 2 min after login | `free -m` | — | | |
| 22 | Boot time | Record seconds from Power to touch UI | `systemd-analyze` | — | | |
