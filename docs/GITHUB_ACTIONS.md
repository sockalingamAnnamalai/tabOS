# Automated build (GitHub Actions)

Workflow: `.github/workflows/build.yml`.

**Triggers:**
- Manual ("Run workflow").
- Pushes to `main` that change OS files.
- Pull requests.
- Tags `v*`, which also create a pre-release.

## Pipeline

| Job | Stage | Fails the build if… |
|---|---|---|
| checks | Static checks: shellcheck, Python syntax, nftables dry run, permissions, secret scan | any check fails |
| checks | **Android isolation lab** (network namespaces, real rules + self-test) | any of the 31 checks fails |
| build ×2 (surface, stock) | `podman build` of the Containerfile: repo key fingerprint, kernel, packages, configuration, `bootc container lint` | a package or file is missing, or the key doesn't match |
| build | Image checks inside the image (`tests/image/check-image.sh`): packages, single kernel + initramfs, kernel options (binder, ath10k, I2C HID, sensors, i915, zram, nftables), services, masks, no installer, no SSH, no host keys | any check fails |
| build | bootc-image-builder → 14 GiB btrfs raw disk image | the builder fails |
| build | Disk validation: GPT, EFI system partition, `EFI/BOOT/BOOTX64.EFI` present | missing |
| build | **UEFI VM boot test** (QEMU + OVMF + KVM, 4 GB RAM): waits for a boot report from the image (Plasma running, firewall active, guard protected, RAM, boot time) | *reported, not blocking* (`continue-on-error`), since VM graphics can differ from the tablet |
| build | `xz` compression, SHA256 (compressed + raw), JSON manifest (version, git SHA, base image digest, builder digest, kernel, package count, sizes), package list | — |
| build | Uploads the image artifact and logs (build, image checks, builder, disk layout, VM report) | — |
| release (tags) | GitHub pre-release with files under 2 GiB (larger images stay as workflow artifacts) | — |

**Pinned:**
- base image: Fedora keeps only the newest `fedora-kinoite:45`, so each build resolves its current digest and records it in the manifest (exact builds are traceable, not repeatable later);
- bootc-image-builder by digest;
- GitHub actions by commit SHA;
- linux-surface signing key by fingerprint.

## Repository settings you need

1. Make the repository **Public**. On private repositories, free accounts get only 500 MB of artifact storage, and each image is several GB. The repository contains no secrets or personal data.
2. Under Settings → Actions → General: "Allow all actions" (or allow `actions/*`), and **Workflow permissions: Read**. The release job asks for `contents: write` itself.
3. No secrets are needed.

## Getting the image

Open the repository → **Actions** → the latest green "build-usb-image" run → **Artifacts** → download `sgo-tablet-…-stock` (or `-surface`). The download is a zip containing the `.img.xz`, its checksums and the manifest.
