#!/bin/bash
# Copy a tabOS update file onto a USB stick on macOS (for "Update tabOS").
#
#   bash tools/mac/copy-update.sh tabos-update-VERSION.zip /Volumes/STICK
#
# The zip is the GitHub build download "tabos-update-<version>". The stick must
# already be formatted ExFAT (FAT32 can't hold files over 4 GB; use Disk Utility
# -> Erase -> ExFAT if needed). Only copies files: nothing on the stick is erased.
set -euo pipefail
zip=${1:?usage: copy-update.sh tabos-update-VERSION.zip /Volumes/STICK}
vol=${2:?usage: copy-update.sh tabos-update-VERSION.zip /Volumes/STICK}
[ -f "$zip" ] || { echo "Not found: $zip"; exit 1; }
[[ "$vol" == /Volumes/?* ]] && [ -d "$vol" ] || { echo "Not a mounted drive: $vol (expected /Volumes/NAME)"; exit 1; }
fs=$(diskutil info "$vol" | awk -F': *' '/File System Personality/{print $2}')
case "$fs" in
    *ExFAT*|*exFAT*) ;;
    *) echo "REFUSING: $vol is formatted \"$fs\". Update files are over 4 GB: erase the stick as ExFAT in Disk Utility first."; exit 1 ;;
esac
archive=$(unzip -Z1 "$zip" | grep '\.ociarchive$' | head -n1)
sig=$(unzip -Z1 "$zip" | grep '\.sigstore\.json$' | head -n1)
sha=$(unzip -Z1 "$zip" | grep '\.ociarchive\.sha256$' | head -n1 || true)
[ -n "$archive" ] && [ -n "$sig" ] && [ -n "$sha" ] || { echo "$zip is not a tabOS update download (needs .ociarchive, .ociarchive.sha256 and .sigstore.json inside)"; exit 1; }
need=$(unzip -l "$zip" | awk -v f="$archive" '$4==f{print $1}')
free=$(df -k "$vol" | awk 'NR==2{print $4*1024}')
[ "$free" -gt "$need" ] || { echo "Not enough space on $vol: need $((need/1000000000 + 1)) GB"; exit 1; }
echo "== Copying $archive ($((need/1000000)) MB) to $vol"
echo "   This can take 20 minutes or more on a slow stick. Do NOT unplug it until"
echo "   this window says \"Stick ejected\"."
unzip -o "$zip" "$archive" "$sha" "$sig" -d "$vol"
echo "== Checking the copy"
want=$(unzip -p "$zip" "$sha" | awk '{print $1}')
got=$(shasum -a 256 "$vol/$archive" | awk '{print $1}')
[ "$want" = "$got" ] || { echo "COPY DAMAGED: checksum mismatch. Copy again or use another stick."; exit 1; }
echo "copy OK"
sync
diskutil eject "$vol" >/dev/null && echo "== Done. Stick ejected: plug it into the tablet and open Update tabOS." || echo "== Done. Eject the stick before unplugging it."
