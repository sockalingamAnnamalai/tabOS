# Performance report

**Status:** the optimizations are configured. **No measurements exist yet.** They come from the CI VM boot test (`vm-report.txt` in the build logs) and from the tablet (test plan section F). Nothing here is a measured result unless it's in the table at the bottom.

## Optimizations applied

| Area | Change | Reason |
|---|---|---|
| Memory | zram swap = RAM size, **zstd** (`/etc/systemd/zram-generator.conf`) | The best compression ratio matters most on 4 GB; zstd CPU cost is acceptable on the 4415Y. If it feels laggy under memory pressure, try lz4. |
| Memory | `vm.swappiness=150`, `vm.page-cluster=0` | Common zram tuning: swap anonymous memory to fast compressed RAM before evicting file cache; no swap readahead. Moderate value (others use 180). Verify under load. |
| Memory | Android not started at boot | Saves ~0.8–1.5 GB until you open Android |
| Memory / CPU | Baloo indexing off; Discover notifier, Plasma Welcome and Avahi off | Background RAM, CPU and wakeups |
| Startup | `NetworkManager-wait-online` off | Boot doesn't wait for the network |
| Power | `thermald` on; NMI watchdog off; Plasma's default power profiles (tuned-ppd) kept | Thermal stability and fewer wakeups |
| Power | Isolation check runs every 3 minutes, **only while Android is running** | No idle timer when Android is closed |
| Storage | Journal capped (64 MB disk, 32 MB RAM) | Fewer USB writes |
| Storage | btrfs root; Android data in `/var/lib/waydroid`, separate from the read-only system | Immutable system, writable data |

Not done (on purpose, for now): filesystem compression mount options (risk of breaking the boot arguments that bootc-image-builder generates), removing Kinoite desktop packages (disk only; it doesn't affect RAM when they're not running).

## Targets and measurements

| Metric | Target | How to measure | CI VM (4 GB, 2 vCPU) | Surface Go |
|---|---|---|---|---|
| Idle RAM after login | < 1.5 GB | `free -m` (Used), 2 min after login | pending first CI run | pending |
| Idle CPU | minimal | `top -d 5`, 1 min | n/a | pending |
| Boot time | < 60 s to touch UI | `systemd-analyze` + stopwatch from Power | pending | pending |
| Touch responsiveness | no persistent lag | Scroll app grid, open apps | n/a | pending |
| Android first setup | reliable | Stopwatch | n/a | pending |
| Android launch (after setup) | reliable | Stopwatch from tap to Android UI | n/a | pending |
| Battery idle drain | record | % drop over 30 min, screen on minimum, idle | n/a | pending |
| Storage used | record | `df -h /` after first boot and after Android | pending | pending |
