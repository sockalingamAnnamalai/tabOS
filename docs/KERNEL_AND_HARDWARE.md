# Kernel and hardware support

## Kernel variants (built side by side)

| Variant | Kernel | Secure Boot | Use when |
|---|---|---|---|
| `surface` | linux-surface 7.3.x for Fedora 45 (`kernel-surface`, from pkg.surfacelinux.com, signing key fingerprint `87DEFA4A…AC421453` verified at build time) + `iptsd` | **Must be off** (or the linux-surface key enrolled with MOK, which is not covered in Phase 1) | You want every Surface-specific patch |
| `stock` | Fedora 45's signed kernel | **Works with Secure Boot on** | First boot test; avoids a BitLocker recovery prompt in Windows |

Both variants get `libwacom-surface` (pen and touch device data). Each initramfs is generic (`--no-hostonly`), so it isn't tied to the build machine.

## Status per component

"Build-verified" means CI checks that the kernel option, driver or firmware is in the image. It does **not** mean the hardware works. Only the physical test plan can confirm that.

| Component | Driver / package | Build-verified | Expected on Go 1 (linux-surface matrix) | Physically confirmed |
|---|---|---|---|---|
| Touchscreen | `i2c_hid_acpi`, `hid_multitouch` | Kernel config | ✓ | Not yet |
| Pen | HID + libwacom-surface | Package + config | ✓ (basic) | Not yet |
| Wi-Fi | `ath10k_pci` + QCA6174 firmware | Config + firmware file | ✓ (older firmware may need the board-file workaround) | Not yet |
| Bluetooth | `btusb` | — | ✓ | Not yet |
| Battery | ACPI battery | — | ✓ | Not yet |
| Rotation | `intel_ish_hid`, `hid_sensor_accel_3d`, iio-sensor-proxy | Config + package | ✓ | Not yet |
| GPU acceleration | `i915` + Mesa | Config | ✓ | Not yet |
| Audio | Intel HDA / SOF | — | ✓ | Not yet |
| Lid / suspend | `surface_gpe`, s2idle | Config | ✓ (higher drain in sleep than Windows; the SD reader may block deep idle) | Not yet |
| Cameras | IPU3 + libcamera | — | Partial | Not a Phase 1 goal |
| Android binder | Fedora uses the **Rust binder** (`CONFIG_ANDROID_BINDER_IPC_RUST=y`) + binderfs | Config | Expected to work with Waydroid | Not yet |

## Known Surface Go issues (from the linux-surface wiki)

- **Firmware update 1.0.34.0** has broken eMMC boot on 64 GB models for some owners. Phase 1 disables firmware updates (fwupd is masked).
- **USB boot:** if the stick isn't detected, try a different port or stick, and avoid USB-A sticks on a USB-C hub.
- **SD card reader** may stop the deepest idle state. Turn it off in UEFI if battery drain in sleep is high.
