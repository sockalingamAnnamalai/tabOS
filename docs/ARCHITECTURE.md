# Architecture and Stage 0 audit

## 1. Repository audit (2026-12-10)

The project started empty: no build system, kernel config, bootloader config, workflows, Waydroid setup or earlier decisions existed. Nothing was overwritten. Decisions made in planning conversations before this point:

- Fedora Atomic base, managed with `bootc`
- Android through Waydroid, with internet only and no access to the home network
- Phase 1 has no iOS-style interface, ambient mode or "Play on TV"
- Verified boot, encryption and automatic updates come later

## 2. Decisions

| # | Decision | Why |
|---|---|---|
| D1 | **Base: Fedora Kinoite 45** (`quay.io/fedora/fedora-kinoite`), pinned by digest. | It's Fedora's maintained atomic KDE image. Plasma Mobile ships in the same Fedora repos and at the same Plasma version (6.8.1), so it installs without conflicts. A minimal `fedora-bootc` base would save disk space but needs the whole KDE stack assembled by hand, which is riskier for a validation prototype. |
| D2 | **Deliverable: a bootable USB disk image (`.img.xz`), not an ISO.** | Fedora Atomic only produces *installer* ISOs (Anaconda), and Phase 1 forbids installing to internal storage. A live ISO keeps changes in RAM; the Android image (~1 GB) plus its data won't fit alongside the desktop in 4 GB. The linux-surface wiki also reports Surface Go firmware failing to boot ISO9660-formatted sticks. A GPT disk image with a FAT32 EFI partition is exactly what the firmware expects. balenaEtcher flashes `.img.xz` directly. Persistence comes for free. |
| D3 | **Two kernel variants built side by side:** `surface` (linux-surface kernel 7.3.x, the spec's choice) and `stock` (Fedora's signed kernel). | linux-surface kernels aren't signed by Microsoft, so Secure Boot must be off. Turning it off can make Windows ask for its **BitLocker recovery key**. The Surface Go 1 is documented to work well on the stock kernel, and the stock variant boots with Secure Boot on. You can test both without a rebuild. |
| D4 | **Plasma Mobile session with autologin** as user `tablet`, who isn't an administrator and has no password. | It's a tablet prototype, so you go straight into the touch interface. Privileged tasks (Android setup, self-test, recovery, diagnostics) are exposed only through narrowly scoped polkit rules. |
| D5 | **firewalld replaced by one nftables ruleset** (`system_files/usr/share/sgo/firewall/sgo.nft`). | One auditable, testable policy. Host inbound is default-deny, which is stricter than Fedora's default. Android isolation can't be undermined by zone settings. |
| D6 | **Android isolation enforced outside Android with three independent layers:** the nftables isolation table, policy-routing rules, and the host forward chain. | Fail-closed: removing any single layer, or both of the first two, still leaves Android without network access. Proven in the lab test (`tests/netlab`). |
| D7 | **Waydroid images download on first launch** from the official Waydroid OTA channels (LineageOS "VANILLA", no Google apps). | Keeps the image small. No Google Play Services without a legal and technical basis. |
| D8 | **Waydroid doesn't start at boot.** It starts on demand when you open Android. | Saves ~1 GB of RAM while Android isn't in use. |
| D9 | **No automatic updates or firmware updates in Phase 1** (bootc and rpm-ostree timers and fwupd are masked). | Avoids unexpected reboots, and UEFI capsule updates that write to internal storage. The linux-surface wiki also warns about a Surface Go 64 GB firmware update that broke eMMC boot. |

## 3. How the image is built

```
Containerfile (Kinoite 45 @digest)
  ├─ build_files/10-repos.sh      linux-surface repo, signing key fingerprint verified
  ├─ build_files/20-kernel.sh     surface | stock kernel, initramfs, libwacom-surface
  ├─ build_files/30-packages.sh   plasma-mobile, plasma-keyboard, waydroid, thermald, …
  ├─ build_files/40-configure.sh  services on/off/masked, version stamp
  └─ system_files/                everything copied verbatim into the OS
GitHub Actions: lint → firewall lab → podman build → image checks
  → bootc-image-builder (raw, btrfs, 14 GiB) → disk validation → UEFI VM boot test
  → xz + SHA256 + manifest → artifacts (and release on tags)
```

## 4. Technical risk register

| Risk | Likelihood | Impact | Mitigation | Status |
|---|---|---|---|---|
| The first CI build fails (base image, package or tool changes) | High | Delays the ISO | Every step fails loudly with a named error, and the logs are uploaded. Expect one or two fix rounds. | Open, needs the first CI run |
| Surface firmware won't boot the stick | Medium | Blocking | GPT + FAT32 ESP with `EFI/BOOT/BOOTX64.EFI`, checked in CI. Try another port or stick; avoid USB-A hubs (wiki). | Needs physical test |
| **BitLocker recovery prompt after Secure Boot is turned off** | Medium–high | You're locked out of Windows without the key | Save the recovery key first (BOOT_AND_USB.md), and test the `stock` variant with Secure Boot on first. | Documented |
| Wi-Fi (ath10k QCA6174) unstable with older Surface Go firmware | Low–medium | No network | Firmware is present (checked in CI). The linux-surface override package isn't available for Fedora 45; manual board-file workaround in TROUBLESHOOTING. | Needs physical test |
| Waydroid with Fedora's **Rust binder** driver | Low–medium | Android won't start | The image check confirms binderfs + binder are enabled. Fallback: report upstream / try the other kernel flavor. | Needs physical test |
| 4 GB RAM too tight with Android + browser | Medium | Slowness | zram (zstd) + swappiness tuning; Android on demand. Measure using the test plan. | Needs measurement |
| Android reaches the router through its **public (WAN) IP** (some routers serve their admin page there) | Low–medium | Router admin exposed to Android | Can't be detected without an external lookup. Documented, with the router setting to fix it. | Known limitation |
| A Waydroid update changes its networking (bridge name or subnet) | Low | Isolation bypass | Fail-closed: unknown traffic has no route. The guard verifies at every Android start and every 3 minutes. | Mitigated |
| An attacker with root on the tablet removes all layers | Low | Isolation bypass | Out of scope for Phase 1 (no verified boot yet). Documented. | Phase 2+ |
| Etcher/USB write errors | Low | Won't boot | Etcher verifies the write; SHA256 published. | Mitigated |

## 5. Implementation plan and status

| Stage | Content | Status |
|---|---|---|
| 0 | Audit, hardware research, architecture, risks | Done (this file, HARDWARE_AUDIT.md) |
| 1 | Foundation: Kinoite + kernel + Plasma Mobile + UEFI disk image | Written; **first CI build not run yet** |
| 2 | Surface hardware integration | Configured; **physical tests pending** |
| 3 | Waydroid + first-launch flow | Written; **needs a CI build + tablet** |
| 4 | Android network isolation | **Done and tested in the lab: 31/31 checks pass** (docs/evidence) |
| 5 | Performance configuration | Configured; **measurements pending** (CI VM + tablet) |
| 6 | GitHub Actions distribution | Written and validated (YAML, pinned actions); **first run pending** |
| 7 | Final validation | Test plan ready; results pending |

## 6. Files

Created (no files existed before): `Containerfile`, `build_files/*`, `build/bib-config.toml`, `system_files/**` (firewall, guard, self-test, Android setup and launcher, diagnostics, units, tuning, safety rules), `tests/static`, `tests/netlab`, `tests/image`, `.github/workflows/build.yml`, `tools/windows/Get-SurfaceHardware.ps1`, `docs/*`, `README.md`, `CHANGELOG.md`.
