# tabOS: a touch-first Linux OS for the Surface Go (Phase 2)

A tablet OS for the Microsoft Surface Go with an iPad-style home screen and Android apps that **can use the internet but can't reach anything on your home network**.

It's built on Fedora Kinoite 45 (Fedora Atomic) with Plasma Mobile and Waydroid. GitHub Actions builds and tests every version, including installing it to an empty disk in a virtual machine and starting the installed system.

> **Status: experimental.** Phase 1 (running from a USB stick) works on a Surface Go. Phase 2 adds **an installer to the tablet's own storage** (it erases what is there) and **focus mode**. Tablet tests still open are listed in docs/SURFACE_GO_TEST_PLAN.md.

## Quick start

1. **Download** the artifact `sgo-tablet-…-surface` from the latest successful run in **Actions** (a zip).
2. **Flash** it to a USB stick from a Mac: `bash tools/mac/flash-usb.sh <the .zip> <disk>` (it writes only the data and verifies it). Other systems: balenaEtcher with the `.img.xz` inside the zip.
3. **Boot the Go from the stick:** shut down, plug in the stick, hold **Volume Down**, press **Power**. The `surface` image needs Secure Boot off.
4. **Use it:** connect Wi-Fi (swipe down from the top), then tap **Android**.
5. **Optional: install to the tablet** with **Install tabOS to this tablet** on the home screen. See docs/INSTALL_TO_TABLET.md first: it erases the tablet's own storage.
6. **Updates** keep your apps and files: put a signed update file on a USB stick and open **Update tabOS**. See docs/UPDATES.md.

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
