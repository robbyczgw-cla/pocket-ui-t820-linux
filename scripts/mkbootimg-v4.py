#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only OR MIT
# Copyright (c) 2026 Robby Czesany
"""Minimal Android boot image header v4 writer (kernel + ramdisk, no signature), page 4096.
usage: mkbootimg-v4.py KERNEL RAMDISK OS_VERSION_HEX OUT [PARTITION_SIZE]
OS_VERSION_HEX is copied from the stock boot.img header (bytes 16..20).
The ramdisk gets four zero bytes in front unless it already starts with one. LK puts vendor_boot's ramdisk (LZ4 legacy,
no end mark, RG556 1.11 and V1.16) right in front of this one, and the kernel's unlz4 reads on until a chunk length of 0
or the next LZ4 magic: a gzip ramdisk right behind it is read as an LZ4 chunk ("Initramfs unpacking failed: Decoding
failed", stage 1 never runs). The zeros end the LZ4
stream; unpack_to_rootfs skips zero bytes between archives, so the ramdisk alone still unpacks."""
import struct, sys
k = open(sys.argv[1], 'rb').read(); r = open(sys.argv[2], 'rb').read()
if r[:1] != b'\0':
    r = b'\0' * 4 + r
osv = int(sys.argv[3], 16); P = 4096
pad = lambda b: b + b'\0' * (-len(b) % P)
hdr = b'ANDROID!' + struct.pack('<IIII', len(k), len(r), osv, 1584) + b'\0' * 16 + struct.pack('<I', 4)
hdr += b'\0' * 1536 + struct.pack('<I', 0)
assert len(hdr) == 1584
out = pad(hdr) + pad(k) + pad(r)
if len(sys.argv) > 5:
    size = int(sys.argv[5]); assert len(out) <= size, 'image larger than partition'
open(sys.argv[4], 'wb').write(out)
