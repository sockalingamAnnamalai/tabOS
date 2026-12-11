# Booting from USB

## What you need

- A USB stick of **16 GB or larger**. USB 3 is much faster; USB-C or USB-A with an adapter both work.
- **balenaEtcher** on any computer.
- The image `sgo-tablet-<version>-<stock|surface>.img.xz` from the GitHub Actions run (see GITHUB_ACTIONS.md).

## Before you start: protect Windows (5 minutes, important)

The OS **never writes to the tablet's internal storage**. Changing UEFI settings can still affect Windows:

1. **Save your BitLocker recovery key.** In Windows, open Settings → Privacy & security → Device encryption, or go to https://aka.ms/myrecoverykey and save the key somewhere off the tablet. If Secure Boot is turned off, Windows may ask for this key on its next start.
2. Run `tools/windows/Get-SurfaceHardware.ps1` (see HARDWARE_AUDIT.md) and keep its file.

## Which image to test first

| Variant | Secure Boot | Notes |
|---|---|---|
| **stock** (recommended first) | Leave **on** | Fedora's signed kernel; no UEFI changes needed |
| **surface** | Must be **off** | linux-surface kernel; may trigger the BitLocker prompt in Windows afterwards |

## Flash

1. Open balenaEtcher → **Flash from file** → choose the `.img.xz`. There's no need to unpack it.
2. **Select target** → the USB stick. Check the size so you don't pick the wrong drive.
3. **Flash!** Etcher verifies the write afterwards.
4. Optional: compare the checksum. The `.img.sha256` file gives the checksum of the unpacked image, which Etcher writes.

## Boot the Surface Go from USB

1. Shut down Windows completely (Start → Power → Shut down).
2. Plug in the USB stick.
3. **Hold Volume Down**, press and release **Power**, and keep holding Volume Down until the screen shows something. The Go starts from USB.
   - If it boots Windows instead: shut down, hold **Volume Up** + Power to open **Surface UEFI**, go to **Boot configuration**, and move **USB Storage** to the top. For the `surface` variant, also go to **Security → Secure Boot → Disabled** here.
4. The first boot takes longer, because the system partition grows to fill the stick. You'll land in Plasma Mobile, already logged in.

## Back to Windows

Shut down, unplug the stick, and power on. If you moved USB to the top of the boot order, that's fine: without the stick it boots Windows. If Windows asks for a **BitLocker recovery key**, enter the key you saved. If you turned off Secure Boot, you can turn it back on in Surface UEFI.

## Safety guarantees in this build

- Boots from the USB stick only. **Nothing installs to the tablet.** There's no installer in the image (CI checks this).
- The internal eMMC/NVMe disk is **hidden from the desktop** and never auto-mounted (udev rule).
- No bootloader entries or EFI variables are written. The stick boots through the standard removable-media path (`EFI/BOOT/BOOTX64.EFI`).
- Growing the partition at first boot runs **only** when the system disk is attached over USB. It refuses internal mmc/nvme disks.
- Firmware updates and automatic OS updates are disabled.

## Persistence

Settings, Wi-Fi passwords, Android and its apps are kept on the USB stick across reboots. Anything on the stick is lost if you re-flash it.

## Faster flashing on a Mac (recommended)

Each build also publishes `IMAGE.img.bmap`, a map of the parts of the image that hold data. Most of the 17.5 GB image is empty space. Keep the `.bmap` next to the `.img.xz` and run:

```bash
bash tools/mac/flash-usb.sh ~/Downloads/IMAGE.img.xz disk4
```

Replace `disk4` with your stick: run `diskutil list external` to find it. The script refuses anything that isn't an external, removable USB disk. It writes only the data blocks, reads them back, and checks each against the map's SHA-256. balenaEtcher writes the whole image, empty space included.
