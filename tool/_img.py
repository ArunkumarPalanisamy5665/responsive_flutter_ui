"""Minimal image loading with no third-party requirement.

Pillow is used when it is installed, because it handles JPEG, WebP, palette
and 16-bit images. When it is absent the pure-stdlib PNG decoder below takes
over, which covers the common case (a PNG screenshot) with nothing to install.
"""
from __future__ import annotations

import struct
import zlib

try:  # pragma: no cover - depends on the host
    from PIL import Image as _PILImage
except Exception:  # pragma: no cover
    _PILImage = None


class Image:
    """An 8-bit RGB image stored as a flat bytearray."""

    __slots__ = ("w", "h", "px")

    def __init__(self, w: int, h: int, px: bytearray):
        self.w, self.h, self.px = w, h, px

    def get(self, x: int, y: int):
        i = (y * self.w + x) * 3
        return self.px[i], self.px[i + 1], self.px[i + 2]

    def resized(self, max_w: int) -> "Image":
        """Box-samples down to `max_w`. Averaging, not nearest-neighbour:
        nearest-neighbour on a 1px hairline border drops it entirely, and
        those borders are exactly what the card detector looks for."""
        if self.w <= max_w:
            return self
        scale = self.w / max_w
        nw = max_w
        nh = max(1, int(self.h / scale))
        out = bytearray(nw * nh * 3)
        for ny in range(nh):
            y0 = int(ny * scale)
            y1 = max(y0 + 1, int((ny + 1) * scale))
            for nx in range(nw):
                x0 = int(nx * scale)
                x1 = max(x0 + 1, int((nx + 1) * scale))
                r = g = b = n = 0
                for yy in range(y0, min(y1, self.h)):
                    base = yy * self.w
                    for xx in range(x0, min(x1, self.w)):
                        i = (base + xx) * 3
                        r += self.px[i]
                        g += self.px[i + 1]
                        b += self.px[i + 2]
                        n += 1
                if n:
                    o = (ny * nw + nx) * 3
                    out[o] = r // n
                    out[o + 1] = g // n
                    out[o + 2] = b // n
        return Image(nw, nh, out)


def _paeth(a: int, b: int, c: int) -> int:
    p = a + b - c
    pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
    if pa <= pb and pa <= pc:
        return a
    return b if pb <= pc else c


def _decode_png(data: bytes) -> Image:
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError("not a PNG file")

    pos = 8
    idat = bytearray()
    w = h = depth = ctype = interlace = 0
    palette = b""
    trns = b""

    while pos < len(data):
        (length,) = struct.unpack(">I", data[pos : pos + 4])
        ctag = data[pos + 4 : pos + 8]
        body = data[pos + 8 : pos + 8 + length]
        pos += 12 + length

        if ctag == b"IHDR":
            w, h, depth, ctype, _, _, interlace = struct.unpack(">IIBBBBB", body)
        elif ctag == b"PLTE":
            palette = body
        elif ctag == b"tRNS":
            trns = body
        elif ctag == b"IDAT":
            idat += body
        elif ctag == b"IEND":
            break

    if interlace:
        raise ValueError(
            "interlaced PNG is not supported by the built-in decoder; "
            "install Pillow (pip install pillow) or re-save the image"
        )
    if depth not in (8, 16):
        if not (depth in (1, 2, 4) and ctype == 3):
            raise ValueError(f"unsupported PNG bit depth {depth}")

    channels = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[ctype]
    raw = zlib.decompress(bytes(idat))

    # Palette and sub-byte depths are expanded after unfiltering.
    bits = depth * channels
    stride = (w * bits + 7) // 8
    bpp = max(1, bits // 8)

    lines = []
    prev = bytearray(stride)
    p = 0
    for _ in range(h):
        ft = raw[p]
        p += 1
        line = bytearray(raw[p : p + stride])
        p += stride
        if ft == 1:
            for i in range(bpp, stride):
                line[i] = (line[i] + line[i - bpp]) & 0xFF
        elif ft == 2:
            for i in range(stride):
                line[i] = (line[i] + prev[i]) & 0xFF
        elif ft == 3:
            for i in range(stride):
                a = line[i - bpp] if i >= bpp else 0
                line[i] = (line[i] + ((a + prev[i]) >> 1)) & 0xFF
        elif ft == 4:
            for i in range(stride):
                a = line[i - bpp] if i >= bpp else 0
                c = prev[i - bpp] if i >= bpp else 0
                line[i] = (line[i] + _paeth(a, prev[i], c)) & 0xFF
        elif ft != 0:
            raise ValueError(f"bad PNG filter type {ft}")
        lines.append(line)
        prev = line

    out = bytearray(w * h * 3)
    step = depth // 8 if depth >= 8 else 0

    for y, line in enumerate(lines):
        for x in range(w):
            if ctype == 3:
                if depth == 8:
                    idx = line[x]
                else:
                    per = 8 // depth
                    byte = line[x // per]
                    shift = 8 - depth * (x % per + 1)
                    idx = (byte >> shift) & ((1 << depth) - 1)
                r, g, b = palette[idx * 3 : idx * 3 + 3]
            elif ctype in (0, 4):
                v = line[x * channels * step]
                r = g = b = v
            else:
                o = x * channels * step
                r, g, b = line[o], line[o + step], line[o + 2 * step]
            i = (y * w + x) * 3
            out[i], out[i + 1], out[i + 2] = r, g, b

    _ = trns  # alpha is composited by the caller via `load`, not needed here
    return Image(w, h, out)


def load(path: str) -> Image:
    """Loads an image as RGB, flattening any alpha onto white."""
    if _PILImage is not None:
        im = _PILImage.open(path)
        if im.mode in ("RGBA", "LA", "P"):
            im = im.convert("RGBA")
            bg = _PILImage.new("RGBA", im.size, (255, 255, 255, 255))
            im = _PILImage.alpha_composite(bg, im)
        im = im.convert("RGB")
        return Image(im.width, im.height, bytearray(im.tobytes()))

    low = path.lower()
    if not low.endswith(".png"):
        raise SystemExit(
            f"{path}: only PNG is supported without Pillow.\n"
            "Install Pillow for JPG/WebP support:  python3 -m pip install pillow"
        )
    with open(path, "rb") as fh:
        return _decode_png(fh.read())
