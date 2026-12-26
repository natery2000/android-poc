"""Reject screenshots containing only a uniform game background and HUD.

The sampling box avoids the HUD and Android system bars. PNG decoding uses the
standard library so the CI smoke test needs no additional packages.
"""
import struct
import sys
import zlib
from pathlib import Path


def decode_png(path):
    data = Path(path).read_bytes()
    assert data[:8] == b"\x89PNG\r\n\x1a\n", "Not a PNG screenshot"
    pos = 8
    compressed = bytearray()
    while pos < len(data):
        length = struct.unpack_from(">I", data, pos)[0]
        kind = data[pos + 4:pos + 8]
        payload = data[pos + 8:pos + 8 + length]
        if kind == b"IHDR":
            width, height, depth, color, _, _, interlace = struct.unpack(">IIBBBBB", payload)
            assert depth == 8 and color in (2, 6) and interlace == 0, (depth, color, interlace)
            channels = 4 if color == 6 else 3
        elif kind == b"IDAT":
            compressed.extend(payload)
        elif kind == b"IEND":
            break
        pos += length + 12
    raw = zlib.decompress(compressed)
    stride = width * channels
    previous = bytearray(stride)
    rows = []
    for y in range(height):
        start = y * (stride + 1)
        kind = raw[start]
        row = bytearray(raw[start + 1:start + stride + 1])
        if kind:
            for i in range(stride):
                a = row[i - channels] if i >= channels else 0
                b = previous[i]
                c = previous[i - channels] if i >= channels else 0
                if kind == 1:
                    predictor = a
                elif kind == 2:
                    predictor = b
                elif kind == 3:
                    predictor = (a + b) // 2
                else:
                    assert kind == 4
                    p = a + b - c
                    da, db, dc = abs(p - a), abs(p - b), abs(p - c)
                    predictor = a if da <= db and da <= dc else (b if db <= dc else c)
                row[i] = (row[i] + predictor) & 255
        rows.append(row)
        previous = row
    return width, height, channels, rows


width, height, channels, rows = decode_png(sys.argv[1])
assert width > height, "Expected landscape gameplay"
colors = set()
bright = 0
visible = 0
count = 0
for y in range(int(height * 0.40), int(height * 0.83), 4):
    for x in range(int(width * 0.25), int(width * 0.75), 4):
        r, g, b = rows[y][x * channels:x * channels + 3]
        colors.add((r // 8, g // 8, b // 8))
        bright += max(r, g, b) > 85
        visible += max(r, g, b) > 35
        count += 1
ratio = bright / count
# Dark materials and black map void intentionally lower overall brightness;
# require substantial non-black textured geometry as well as bright detail.
coverage = visible / count
print(f"3D scene pixel check: {len(colors)} color bins, {coverage:.1%} geometry, {ratio:.1%} highlights")
assert len(colors) >= 24 and coverage >= 0.18 and ratio >= 0.015, "3D scene appears blank, uniform or obscured"
