# Installing tabOS to the tablet's own storage (Phase 2)

Running from a USB 2.0 stick makes apps hang now and then: the stick is slow
at the small reads and writes apps make. The Surface Go's own storage (eMMC on
the 64 GB model) is many times faster. **Install tabOS to this tablet** copies
tabOS from the USB stick to it.

## Before you start

- **Everything on the tablet's own storage is erased**: the operating system on
  it now (FydeOS on this tablet) and all its files. Copy anything you want to
  keep first. Getting FydeOS back means reinstalling it with FydeOS's own installer.
- Plug in the charger. The installer refuses to start below 30% battery.
- Allow 30-60 minutes from a USB 2.0 stick. Most of it is step 1, copying the
  system (about 7 GB) onto the stick before installing it.
- Your Android apps and files on the USB stick are **not** copied. The installed
  tablet starts fresh, like a newly flashed stick.

## Steps

1. Start the tablet from the USB stick as usual.
2. Tap **Install tabOS to this tablet** on the home screen.
3. Check the disk it shows (for example "64 GB internal storage"), tap
   **Continue**, then type **ERASE** to confirm.
4. Wait for **tabOS is installed on this tablet**. Tap **Shut down now**.
5. Unplug the USB stick, then press the power button. The tablet starts from
   its own storage.

Keep the USB stick: it can start the tablet and reinstall tabOS later.

After installing: updates no longer need a reinstall. Use **Update tabOS** with
an update file on a USB stick (docs/UPDATES.md). To lock the tablet, set a PIN in
Tools → Screen lock PIN.

## What the installer will and won't do

- It only runs when you start it and type ERASE. Nothing installs automatically.
- It only works while tabOS runs from a USB drive, and only installs to
  built-in storage: never to USB drives, memory cards, or the stick it is running from.
- It uses bootc, the same tool the OS is built with: `bootc image copy-to-storage`
  then `bootc install to-disk`. It adds a "tabOS" entry to the firmware's boot list.
- The log is in `/var/log/sgo-install.log` on the USB stick, and in Tablet diagnostics.

## How it was tested

Every build installs tabOS from the USB image to an empty 40 GB disk in a
virtual machine, then starts the virtual machine from that disk alone and checks
that the touch shell, the tablet account, the firewall and the Android
protection all work. **It has not yet been run on a real Surface Go.** The
first install on your tablet is the first on real hardware.
