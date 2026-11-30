#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only OR MIT
# Copyright (c) 2026 Robby Czesany
"""Prepend a 1.5 MiB branch stub to an arm64 Image for Unisoc LK.
LK copies the kernel to 0x80080000 (text_offset 0x80000) and jumps there; kernels >= 5.8 need a 2 MiB-aligned
start. Same idea as F50 upstream/wrap-image.py (github.com/TianWen6654/F50-sistation @ aff105fa), rewritten here.
usage: wrap-image.py Image Image.lk [--diag]
--diag: the stub first paints bar 0 (rows 80..129, white) into LK's framebuffer at 0xb0000000 (1080 px x 4 B per row),
        then branches to the Image (optional boot diagnostics; x0-x3 untouched, MMU and caches are off here)."""
import struct, sys
GAP = 0x180000
img = open(sys.argv[1], 'rb').read()
if img[56:60] != b'ARMd': sys.exit('not an arm64 Image')
_, _, _, image_size, flags = struct.unpack_from('<IIQQQ', img, 0)
hdr = struct.pack('<IIQQQQQQ', 0x14000000 | (GAP // 4), 0, 0x80000, GAP + image_size, flags, 0, 0, 0) + b'ARMd' + struct.pack('<I', 0)
code = b''
if len(sys.argv) > 3 and sys.argv[3] == '--diag':
    off = 80 * 4320                  # bar 0
    words = 50 * 1080
    ins = [0xD2A00000 | (0xb000 << 5) | 9,           # movz x9, #0xb000, lsl #16   -> 0xb0000000
           0xD2800000 | ((off & 0xffff) << 5) | 12,   # movz x12, #off[15:0]
           0xF2A00000 | ((off >> 16) << 5) | 12,      # movk x12, #off[31:16], lsl #16
           0x8B0C0129,                               # add x9, x9, x12
           0xD2800000 | (words << 5) | 10,           # movz x10, #words
           0x1280000B,                               # movn w11, #0  (0xffffffff)
           0xB800452B,                               # 1: str w11, [x9], #4
           0xF100054A,                               # subs x10, x10, #1
           0x54FFFFC1,                               # b.ne 1b
           0xD5033F9F]                               # dsb sy
    here = 0x40 + 4 * len(ins)
    ins.append(0x14000000 | ((GAP - here) // 4))     # b Image
    code = b''.join(struct.pack('<I', i) for i in ins)
    hdr = struct.pack('<I', 0x14000000 | (0x40 // 4)) + hdr[4:]   # first word: b code
pre = hdr + b'\0' * (0x40 - len(hdr)) + code if code else hdr
open(sys.argv[2], 'wb').write(pre + b'\0' * (GAP - len(pre)) + img)
