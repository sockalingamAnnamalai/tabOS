#!/bin/bash
# Flash a tabOS USB image to a USB stick on macOS and verify it byte-for-byte.
# Usage: bash tools/mac/flash-usb.sh <image.img.xz> <diskN> <expected-raw-sha256> <raw-bytes>
# Refuses anything that is not an external, removable USB disk.
set -euo pipefail
img=$1 disk=$2 want=$3 bytes=$4

[ -f "$img" ] || { echo "Image not found: $img"; exit 1; }
[[ "$disk" =~ ^disk[0-9]+$ ]] || { echo "Disk must look like disk4"; exit 1; }
info=$(diskutil info "$disk") || { echo "No such disk: $disk"; exit 1; }
grep -Eq 'Protocol: +USB' <<<"$info" || { echo "REFUSING: $disk is not a USB disk"; exit 1; }
grep -Eq 'Device Location: +External' <<<"$info" || { echo "REFUSING: $disk is not external"; exit 1; }
grep -Eq 'Removable Media: +Removable' <<<"$info" || { echo "REFUSING: $disk is not removable"; exit 1; }
grep -Eq 'Device / Media Name|Disk Size' <<<"$info" && grep -E 'Device / Media Name|Disk Size' <<<"$info"
(( bytes % 1048576 == 0 )) || { echo "Image size is not a whole number of MiB"; exit 1; }
mib=$(( bytes / 1048576 ))

echo "== Unmounting /dev/$disk"
diskutil unmountDisk "/dev/$disk"
echo "== Writing (about 10-20 minutes; your Mac password is needed once)"
xz -dc "$img" | sudo dd of="/dev/r$disk" bs=1m status=progress
sync
echo "== Verifying: reading the stick back and comparing checksums"
got=$(sudo dd if="/dev/r$disk" bs=1m count="$mib" 2>/dev/null | shasum -a 256 | awk '{print $1}')
echo "expected $want"
echo "on stick $got"
if [ "$got" = "$want" ]; then
    diskutil eject "/dev/$disk" >/dev/null && echo "FLASH VERIFIED OK - stick ejected, you can unplug it."
else
    echo "VERIFY FAILED - the stick did not store the data correctly. Try another stick."
    exit 1
fi
