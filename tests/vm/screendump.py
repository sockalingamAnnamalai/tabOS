#!/usr/bin/env python3
"""Save a PNG screenshot of a QEMU VM through its monitor socket.
usage: screendump.py MONITOR_SOCKET OUTPUT.png   (stdlib only)"""
import os, socket, struct, sys, time, zlib

sock, out = sys.argv[1], sys.argv[2]
ppm = out + ".ppm"
s = socket.socket(socket.AF_UNIX)
s.connect(sock)
time.sleep(1)
s.recv(65536)
s.sendall(f"screendump {os.path.abspath(ppm)}\n".encode())
time.sleep(3)
s.close()
d = open(ppm, "rb").read()
os.remove(ppm)
parts = d.split(b"\n", 3)
w, h = map(int, parts[1].split())
px = parts[3]
raw = b"".join(b"\0" + px[y * w * 3:(y + 1) * w * 3] for y in range(h))
chunk = lambda t, b: struct.pack(">I", len(b)) + t + b + struct.pack(">I", zlib.crc32(t + b))
png = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
       + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))
open(out, "wb").write(png)
os.chmod(out, 0o644)
print("screenshot", out, w, "x", h)
