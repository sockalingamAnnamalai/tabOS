# Hardware audit

## What we know and what must be confirmed

Reported by the owner: **Surface Go, 1st generation, 4 GB RAM, 64 GB storage.** This is **not yet confirmed on the device.** Every Surface Go generation is Intel x86-64, so one image covers all of them. The expected parts differ by generation:

| Component | Surface Go 1 (2018), expected for 4 GB / 64 GB | Go 2 / Go 3 differences |
|---|---|---|
| CPU | Intel Pentium Gold 4415Y (2 cores / 4 threads, 1.6 GHz) | Go 2: Pentium 4425Y or Core m3-8100Y; Go 3: Pentium 6500Y or i3-10100Y |
| GPU | Intel HD Graphics 615 (i915 driver) | UHD 615 |
| RAM | 4 GB LPDDR3 | — |
| Storage | **64 GB eMMC** (appears as `mmcblk0` in Linux) | 128 GB models use an SSD |
| Touchscreen | I2C HID multitouch (works on mainline kernels) | Same approach |
| Pen | Surface Pen over the same HID digitizer; pen data via libwacom-surface | — |
| Wi-Fi | Qualcomm Atheros QCA6174 (ath10k) | Go 2/3: Intel AX200/AX201 |
| Bluetooth | QCA6174 Bluetooth (btusb) | Intel |
| Battery | ACPI battery | Go 3 has a footnote in the linux-surface matrix |
| Rotation | Intel Sensor Hub (ISH) → HID accelerometer → iio-sensor-proxy | Same |
| Audio | Intel HD Audio (Realtek codec) | — |
| Cameras | Intel IPU3; libcamera support with kernel ≥ 6.14 (linux-surface matrix footnote 26) | Same |

Sources: the linux-surface *Supported Devices and Features* matrix and the *Surface Go* wiki page (checked 2026-12-10). The matrix lists touch, pen, sensors and battery as working on Go 1/2/3, and cameras as working with libcamera.

## Collecting the real hardware details (from Windows, 2 minutes)

1. Copy `tools/windows/Get-SurfaceHardware.ps1` to the tablet, for example on a USB stick.
2. Right-click Start, choose **Terminal**, and run:
   ```
   powershell -ExecutionPolicy Bypass -File .\Get-SurfaceHardware.ps1
   ```
3. It saves `surface-hardware.txt` on the Desktop. Send that file back.

The script is read-only. It records the model, CPU, RAM, GPU, storage type, Wi-Fi, Bluetooth, touch, pen, sensor, audio, camera and battery devices, and whether **Secure Boot** and **BitLocker / device encryption** are on. The last two decide which image variant to test first. Device instance serials are trimmed.

## From Linux (once booted)

Open **Tablet diagnostics** on the tablet. It saves a text file with the DMI model, CPU, PCI and USB devices, loaded drivers, input devices, sensors and battery. It also includes firewall and Android status.
