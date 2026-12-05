#!/usr/bin/env python3
"""Draw the StationCoach app icon: a charcoal field, an amber ring, four stations."""

import struct
import zlib
from pathlib import Path

SIZE = 1024
BACKGROUND = (18, 17, 14, 255)
AMBER = (240, 162, 2, 255)
INK = (18, 17, 14, 255)


def png(pixels: bytes) -> bytes:
    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    raw = b"".join(b"\x00" + pixels[y * SIZE * 4 : (y + 1) * SIZE * 4] for y in range(SIZE))
    return b"".join(
        [
            b"\x89PNG\r\n\x1a\n",
            chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0)),
            chunk(b"IDAT", zlib.compress(raw, 9)),
            chunk(b"IEND", b""),
        ]
    )


def main() -> None:
    pixels = bytearray(BACKGROUND * (SIZE * SIZE))
    center = SIZE / 2
    outer = 390
    inner = 332
    stations = (
        (center, center - 300, 54),
        (center + 300, center, 28),
        (center, center + 300, 28),
        (center - 300, center, 28),
    )

    def set_pixel(x: int, y: int, color: tuple[int, int, int, int]) -> None:
        if 0 <= x < SIZE and 0 <= y < SIZE:
            offset = (y * SIZE + x) * 4
            pixels[offset : offset + 4] = bytes(color)

    for y in range(SIZE):
        dy = y - center
        for x in range(SIZE):
            dx = x - center
            distance = (dx * dx + dy * dy) ** 0.5
            if inner <= distance <= outer:
                set_pixel(x, y, AMBER)

    # The large mark at the top is the station you are on. The other three are still ahead.
    for sx, sy, radius in stations:
        for y in range(int(sy - radius - 1), int(sy + radius + 2)):
            for x in range(int(sx - radius - 1), int(sx + radius + 2)):
                distance = (x - sx) ** 2 + (y - sy) ** 2
                if distance <= radius * radius:
                    set_pixel(x, y, AMBER)
                if distance <= (radius * 0.42) ** 2:
                    set_pixel(x, y, INK)

    destination = Path(__file__).resolve().parents[1] / "ios/StationCoach/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
    destination.write_bytes(png(bytes(pixels)))
    print(destination)


if __name__ == "__main__":
    main()
