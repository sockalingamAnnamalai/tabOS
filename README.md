# Surface Go Tablet OS: Phase 1 (USB prototype)

A touch-first Linux OS for the Microsoft Surface Go that runs from a USB stick, leaves Windows untouched, and runs Android apps that **can use the internet but can't reach anything on your home network**.

It's built on Fedora Kinoite 45 (Fedora Atomic) with Plasma Mobile and Waydroid. The image is built automatically by GitHub Actions.

> **Status: experimental.** The Android network isolation is implemented and passes all 30 automated lab checks. The OS image build, the VM boot test and all tablet hardware tests are **pending the first GitHub Actions run and your tablet**. See docs/SURFACE_GO_TEST_PLAN.md.

## Quick start

1. **Put this folder on GitHub** as a **public** repository (no secrets inside). Then open **Actions** → **build-usb-image** → **Run workflow**. A build takes about 1–2 hours.
2. **Download** the artifact `sgo-tablet-…-stock` from the finished run and unzip it. You get an `.img.xz` file.
3. **Before touching UEFI**, save your Windows **BitLocker recovery key** (https://aka.ms/myrecoverykey).
4. **Flash** the `.img.xz` to a 16 GB+ USB stick with **balenaEtcher**.
5. **Boot the Go:** shut down, plug in the stick, hold **Volume Down**, press **Power**.
6. **Use it:** connect Wi-Fi (swipe down from the top), then tap **Android**.

To get back to Windows, shut down, unplug the stick and power on.

## Build it yourself (Linux x86-64 with podman)

```bash
sudo podman build --build-arg KERNEL_FLAVOR=stock -t localhost/sgo-tablet:stock .
```

```bash
sudo podman run --rm -v "$PWD/tests/image:/t:ro" localhost/sgo-tablet:stock bash /t/check-image.sh
```

```bash
sudo bash tests/netlab/run-isolation-tests.sh
```

Building the USB disk image needs bootc-image-builder; the exact command is in `.github/workflows/build.yml`.

## Layout

| Path | What |
|---|---|
| `Containerfile`, `build_files/` | The OS image recipe |
| `system_files/` | Files placed into the OS: firewall, Android guard and self-test, launchers, services, tuning |
| `build/bib-config.toml` | USB disk image settings |
| `tests/` | Static checks, Android isolation lab, in-image checks |
| `.github/workflows/build.yml` | Automated build, tests, image, checksums, manifest |
| `tools/windows/Get-SurfaceHardware.ps1` | Hardware identification from Windows |
| `docs/` | All documentation (below) |

## Documentation

| Topic | Document |
|---|---|
| Architecture, decisions and risks | [ARCHITECTURE](docs/ARCHITECTURE.md) |
| Hardware identification | [HARDWARE_AUDIT](docs/HARDWARE_AUDIT.md) |
| Kernel and driver status | [KERNEL_AND_HARDWARE](docs/KERNEL_AND_HARDWARE.md) |
| Touch interface | [FUNCTIONAL_UI](docs/FUNCTIONAL_UI.md) |
| Android | [WAYDROID_SETUP](docs/WAYDROID_SETUP.md) |
| Network isolation | [ANDROID_NETWORK_SECURITY](docs/ANDROID_NETWORK_SECURITY.md) |
| Performance | [PERFORMANCE_REPORT](docs/PERFORMANCE_REPORT.md) |
| Flashing and booting | [BOOT_AND_USB](docs/BOOT_AND_USB.md) |
| Build pipeline | [GITHUB_ACTIONS](docs/GITHUB_ACTIONS.md) |
| Test plan and results | [SURFACE_GO_TEST_PLAN](docs/SURFACE_GO_TEST_PLAN.md) |
| Help | [TROUBLESHOOTING](docs/TROUBLESHOOTING.md) |
| Limitations | [KNOWN_LIMITATIONS](docs/KNOWN_LIMITATIONS.md) |
