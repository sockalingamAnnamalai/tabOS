#!/usr/bin/env python3
"""Write only the data blocks of a compressed disk image to a USB stick, then verify them.

Usage (as root): bmap-flash.py IMAGE.img.xz IMAGE.img.bmap /dev/rdiskN
(IMAGE.img.xz may be "-" to read the compressed image from standard input.)

The .bmap file (bmaptool format 2.0, made in CI with `bmaptool create`) lists the
block ranges of the image that contain data, each with a SHA-256. Unlisted ranges
are empty space in the image and are skipped. Every written range is checked twice:
against the map while decompressing (proves the download), and by reading it back
from the stick (proves the stick stored it).
"""
import hashlib
import lzma
import os
import sys
import time
import xml.etree.ElementTree as ET

CHUNK = 4 * 1024 * 1024


def load_map(path):
    root = ET.parse(path).getroot()
    if root.get("version", "").split(".")[0] != "2":
        sys.exit(f"unsupported bmap version {root.get('version')}")
    if root.findtext("ChecksumType", "").strip() != "sha256":
        sys.exit("bmap must use sha256 checksums")
    bs = int(root.findtext("BlockSize"))
    size = int(root.findtext("ImageSize"))
    ranges = []
    for r in root.find("BlockMap"):
        a, _, b = r.text.strip().partition("-")
        first, last = int(a), int(b or a)
        ranges.append((first * bs, (last + 1) * bs, r.get("chksum")))
    ranges.sort()
    return size, bs, ranges


def fmt(n):
    return f"{n / 1e9:.2f} GB"


def main():
    img, bmap, dev = sys.argv[1:4]
    size, bs, ranges = load_map(bmap)
    total = sum(e - s for s, e, _ in ranges)
    print(f"image {fmt(size)}, data to write {fmt(total)} in {len(ranges)} ranges")

    fd = os.open(dev, os.O_RDWR)
    done, t0, pos = 0, time.time(), 0
    with lzma.open(sys.stdin.buffer if img == "-" else img, "rb") as src:
        for start, end, want in ranges:
            # Skip empty space in the image (decompress and discard).
            while pos < start:
                n = len(src.read(min(CHUNK, start - pos)))
                if n == 0:
                    sys.exit("image ended early")
                pos += n
            h = hashlib.sha256()
            off = start
            while off < end:
                buf = src.read(min(CHUNK, end - off))
                if not buf:
                    sys.exit("image ended early")
                h.update(buf)
                os.pwrite(fd, buf, off)
                off += len(buf)
                done += len(buf)
            pos = end
            if h.hexdigest() != want:
                sys.exit(f"DOWNLOAD CORRUPT: range {start}-{end} does not match the map")
            el = time.time() - t0
            rate = done / el if el else 0
            eta = (total - done) / rate if rate else 0
            print(f"\rwritten {fmt(done)} / {fmt(total)}  {rate / 1e6:.1f} MB/s  about {eta / 60:.0f} min left   ",
                  end="", flush=True)
    os.fsync(fd)
    print("\nverifying: reading the written data back from the stick")
    os.close(fd)
    fd = os.open(dev, os.O_RDONLY)
    checked = 0
    for start, end, want in ranges:
        h = hashlib.sha256()
        off = start
        while off < end:
            buf = os.pread(fd, min(CHUNK, end - off), off)
            if not buf:
                sys.exit("could not read back from the stick")
            h.update(buf)
            off += len(buf)
        checked += end - start
        if h.hexdigest() != want:
            sys.exit(f"\nVERIFY FAILED at {start}-{end}: the stick did not store the data correctly")
        print(f"\rverified {fmt(checked)} / {fmt(total)}   ", end="", flush=True)
    os.close(fd)
    print("\nOK")


if __name__ == "__main__":
    main()
