# Changelog

## 0.1.0-dev (2026-12-10): Phase 1, first implementation

- **Architecture:** Fedora Kinoite 45 (pinned digest) as the base. Two kernel variants: linux-surface 7.3.x (key fingerprint verified) and stock Fedora. Output is a UEFI USB disk image, not an ISO (see ARCHITECTURE D2).
- **Touch UI:** Plasma Mobile with autologin, plasma-keyboard as the input method, iio-sensor-proxy for rotation. Background services trimmed (Baloo, Discover notifier, Plasma Welcome, Avahi, wait-online).
- **Android:** Waydroid preinstalled, with a first-launch flow (space check, official OTA download with retries, isolation check, self-test before showing Android).
- **Android network isolation:** host default-deny firewall (replaces firewalld), an isolation table, fail-closed policy routing, a guard with fingerprint verification, lockdown and recovery, and a self-test with counter-based proof and a leak detector.
- **Test lab:** network-namespace lab with 30 checks, all passing locally.
- **Performance:** zram (zstd, size = RAM), swappiness 150, page-cluster 0, thermald, journal caps, Android started on demand.
- **Safety:** internal eMMC/NVMe hidden from the desktop; first-boot partition growth only on USB disks; fwupd and automatic updates masked; no installer, SSH or admin account.
- **CI:** lint, isolation lab, image build ×2, in-image checks, bootc-image-builder, disk validation, UEFI VM boot report, xz + SHA256 + manifest, artifacts, tagged pre-releases.
- **Tools:** Windows hardware identification script and a Linux diagnostics collector.
