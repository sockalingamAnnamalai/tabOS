#!/bin/bash
# Flash a tabOS USB image to a USB stick on macOS and verify it.
#
#   bash tools/mac/flash-usb.sh IMAGE.img.xz diskN
#   bash tools/mac/flash-usb.sh ARTIFACT.zip diskN   (the GitHub download, not unpacked)
#
# If IMAGE.img.bmap sits next to the image, only the data blocks are written and
# verified (much faster). Otherwise the whole image is written and checked against
# IMAGE.img.sha256. Refuses anything that is not an external, removable USB disk.
set -euo pipefail
img=$1 disk=$2
here=$(cd "$(dirname "$0")" && pwd)
base=${img%.xz}
zip=""
if [[ "$img" == *.zip ]]; then
    # Read the image straight out of the GitHub artifact zip (saves 4 GB of disk space).
    zip=$img
    member=$(unzip -Z1 "$zip" | grep '\.img\.xz$' | head -n1)
    [ -n "$member" ] || { echo "No .img.xz inside $zip"; exit 1; }
    base="$(dirname "$zip")/${member%.xz}"
    [ -f "$base.bmap" ] || unzip -o -q "$zip" "${member%.xz}.bmap" -d "$(dirname "$zip")"
    [ -f "$base.bmap" ] || { echo "No block map inside $zip"; exit 1; }
fi

[ -f "$img" ] || { echo "Image not found: $img"; exit 1; }
[[ "$disk" =~ ^disk[0-9]+$ ]] || { echo "Disk must look like disk4"; exit 1; }
info=$(diskutil info "$disk") || { echo "No such disk: $disk"; exit 1; }
grep -Eq 'Protocol: +USB' <<<"$info" || { echo "REFUSING: $disk is not a USB disk"; exit 1; }
grep -Eq 'Device Location: +External' <<<"$info" || { echo "REFUSING: $disk is not external"; exit 1; }
grep -Eq 'Removable Media: +Removable' <<<"$info" || { echo "REFUSING: $disk is not removable"; exit 1; }
grep -E 'Device / Media Name|Disk Size' <<<"$info"

echo "== Unmounting /dev/$disk"
diskutil unmountDisk "/dev/$disk"

if [ -f "$base.bmap" ]; then
    echo "== Writing only the data blocks (your Mac password is needed once)"
    if [ -n "$zip" ]; then
        sudo -v
        unzip -p "$zip" "$member" | sudo /usr/bin/python3 "$here/bmap-flash.py" - "$base.bmap" "/dev/r$disk"
    else
        sudo /usr/bin/python3 "$here/bmap-flash.py" "$img" "$base.bmap" "/dev/r$disk"
    fi
else
    [ -f "$base.sha256" ] || { echo "Need $base.bmap or $base.sha256 next to the image"; exit 1; }
    want=$(awk '{print $1}' "$base.sha256")
    bytes=$(xz --robot --list "$img" | awk '/^totals/{print $5}')
    (( bytes % 1048576 == 0 )) || { echo "Image size is not a whole number of MiB"; exit 1; }
    echo "== Writing the whole image (your Mac password is needed once)"
    xz -dc "$img" | sudo dd of="/dev/r$disk" bs=1m status=progress
    sync
    echo "== Verifying: reading the stick back and comparing checksums"
    got=$(sudo dd if="/dev/r$disk" bs=1m count="$((bytes / 1048576))" 2>/dev/null | shasum -a 256 | awk '{print $1}')
    [ "$got" = "$want" ] || { echo "VERIFY FAILED - the stick did not store the data correctly. Try another stick."; exit 1; }
fi
diskutil eject "/dev/$disk" >/dev/null && echo "FLASH VERIFIED OK - stick ejected, you can unplug it."
