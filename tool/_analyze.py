"""Deterministic design extraction from a screenshot.

This is measurement, not recognition. Everything here is derived from pixels
by arithmetic, so the same image always yields the same specification and no
model or network call is involved. What it cannot do is read *meaning* — it
reports "a card-like region here", never "this is the revenue card".
"""
from __future__ import annotations

import colorsys
from dataclasses import dataclass, field, asdict

from _img import Image

# Analysis runs on a downsampled copy. 520px keeps 1px hairlines detectable
# after box-averaging while keeping a pure-Python pass under a second.
ANALYSIS_WIDTH = 520


def hexof(c) -> str:
    return "#%02X%02X%02X" % (c[0], c[1], c[2])


def dist2(a, b) -> int:
    return (a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2 + (a[2] - b[2]) ** 2


def saturation(c) -> float:
    return colorsys.rgb_to_hsv(c[0] / 255, c[1] / 255, c[2] / 255)[1]


def luminance(c) -> float:
    def ch(v):
        v /= 255
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    return 0.2126 * ch(c[0]) + 0.7152 * ch(c[1]) + 0.0722 * ch(c[2])


def contrast(a, b) -> float:
    la, lb = luminance(a), luminance(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


@dataclass
class Region:
    x: int
    y: int
    w: int
    h: int
    fill: str
    radius: int

    @property
    def area(self) -> int:
        return self.w * self.h


@dataclass
class DesignSpec:
    source: str
    width: int
    height: int
    orientation: str
    background: str
    surface: str
    accent: str
    on_background: str
    palette: list = field(default_factory=list)
    radius: int = 12
    gutter: int = 16
    has_sidebar: bool = False
    sidebar_width: int = 0
    has_bottom_nav: bool = False
    bottom_nav_items: int = 0
    bottom_nav_style: str = "materialMinimal"
    has_app_bar: bool = False
    outlined_surfaces: bool = True
    cards: list = field(default_factory=list)
    card_columns: int = 1
    notes: list = field(default_factory=list)

    def to_dict(self):
        d = asdict(self)
        d["cards"] = [asdict(c) if not isinstance(c, dict) else c for c in self.cards]
        return d


def _quantize(img: Image, k: int = 6, iters: int = 8):
    """K-means over a sampled subset, seeded deterministically."""
    step = max(1, (img.w * img.h) // 9000)
    pts = []
    for i in range(0, img.w * img.h, step):
        o = i * 3
        pts.append((img.px[o], img.px[o + 1], img.px[o + 2]))
    if not pts:
        return []

    # Deterministic farthest-point seeding beats random init and removes
    # any run-to-run variation, which matters for idempotent output.
    cents = [pts[0]]
    while len(cents) < k:
        best, bd = None, -1
        for p in pts[:: max(1, len(pts) // 600)]:
            d = min(dist2(p, c) for c in cents)
            if d > bd:
                bd, best = d, p
        if best is None:
            break
        cents.append(best)

    for _ in range(iters):
        buckets = [[] for _ in cents]
        for p in pts:
            bi = min(range(len(cents)), key=lambda i: dist2(p, cents[i]))
            buckets[bi].append(p)
        moved = []
        for bi, bucket in enumerate(buckets):
            if not bucket:
                moved.append(cents[bi])
                continue
            n = len(bucket)
            moved.append((
                sum(p[0] for p in bucket) // n,
                sum(p[1] for p in bucket) // n,
                sum(p[2] for p in bucket) // n,
            ))
        if moved == cents:
            break
        cents = moved

    counts = [0] * len(cents)
    for p in pts:
        counts[min(range(len(cents)), key=lambda i: dist2(p, cents[i]))] += 1
    total = sum(counts) or 1
    out = [
        {"hex": hexof(c), "rgb": list(c), "share": round(n / total, 4)}
        for c, n in zip(cents, counts)
    ]
    out.sort(key=lambda e: -e["share"])
    return out


def _mode_color(img: Image, xs, ys):
    """Most frequent coarsely-binned colour over the given coordinates."""
    hist = {}
    for y in ys:
        for x in xs:
            c = img.get(x, y)
            key = (c[0] // 8, c[1] // 8, c[2] // 8)
            e = hist.get(key)
            if e is None:
                hist[key] = [1, c[0], c[1], c[2]]
            else:
                e[0] += 1
                e[1] += c[0]
                e[2] += c[1]
                e[3] += c[2]
    if not hist:
        return (255, 255, 255)
    n, r, g, b = max(hist.values(), key=lambda e: e[0])
    return (r // n, g // n, b // n)


def _near(a, b, tol=10) -> bool:
    return dist2(a, b) <= tol * tol * 3


def _runs(flags, min_len):
    """Contiguous True runs of at least `min_len`, as (start, end) pairs."""
    out, start = [], None
    for i, f in enumerate(flags):
        if f and start is None:
            start = i
        elif not f and start is not None:
            if i - start >= min_len:
                out.append((start, i))
            start = None
    if start is not None and len(flags) - start >= min_len:
        out.append((start, len(flags)))
    return out


def _corner_radius(img: Image, reg, fill, outside) -> int:
    """Walks down the region's left edge counting the inset of the fill."""
    insets = []
    for dy in range(0, min(24, reg[3])):
        y = reg[1] + dy
        inset = 0
        for dx in range(0, min(28, reg[2])):
            c = img.get(reg[0] + dx, y)
            if dist2(c, fill) < dist2(c, outside):
                break
            inset += 1
        insets.append(inset)
    if not insets:
        return 0
    # The radius is where the inset stops shrinking.
    r = 0
    for i, v in enumerate(insets):
        if v == 0:
            r = i
            break
    return r


def _vertical_divider_x(img: Image, bg) -> int:
    """Finds a full-height hairline in the left third, returning its x.

    A premium sidebar is frequently the same fill as the page and is set off
    only by a one-pixel rule. Scoring columns by how consistently they differ
    from both neighbours finds that rule without assuming a colour.
    """
    W, H = img.w, img.h
    ys = list(range(int(H * 0.15), int(H * 0.9), max(1, H // 120)))
    if not ys:
        return 0
    best_x, best_score = 0, 0.0
    for x in range(int(W * 0.06), int(W * 0.34)):
        hits = 0
        for y in ys:
            c = img.get(x, y)
            l = img.get(max(0, x - 2), y)
            r = img.get(min(W - 1, x + 2), y)
            if contrast(c, l) > 1.04 and contrast(c, r) > 1.02 and \
                    luminance(c) < luminance(l):
                hits += 1
        score = hits / len(ys)
        if score > best_score:
            best_x, best_score = x, score
    # A sidebar rule runs essentially the full height; a card's left edge runs
    # only the height of that card. Span is what separates them — a colour
    # test cannot, because the most common premium sidebar is the SAME fill as
    # the page and is set off by the rule alone.
    return best_x if best_score > 0.80 else 0


def _dominant_saturated(img: Image, bg, surface):
    """Most frequent clearly-saturated colour, ignoring page and card fills."""
    hist = {}
    for y in range(0, img.h, 2):
        for x in range(0, img.w, 2):
            c = img.get(x, y)
            if saturation(c) <= 0.25:
                continue
            if _near(c, bg, 20) or _near(c, surface, 20):
                continue
            key = (c[0] // 10, c[1] // 10, c[2] // 10)
            e = hist.get(key)
            if e is None:
                hist[key] = [1, c[0], c[1], c[2]]
            else:
                e[0] += 1
                e[1] += c[0]
                e[2] += c[1]
                e[3] += c[2]
    if not hist:
        return None
    # Require a real presence so a stray antialiased pixel cannot win.
    n, r, g, b = max(hist.values(), key=lambda e: e[0])
    if n < 12:
        return None
    return (r // n, g // n, b // n)


def analyze(img_full: Image, source: str) -> DesignSpec:
    img = img_full.resized(ANALYSIS_WIDTH)
    W, H = img.w, img.h
    sx = img_full.w / W  # scale back to real pixels

    def up(v):
        return int(round(v * sx))

    palette = _quantize(img)

    # --- Page background.
    #
    # Sampled from a central band, NOT the outer frame. The frame is exactly
    # where an app bar and a bottom navigation bar sit, and those are commonly
    # a different colour from the body. Reading the frame made a themed app
    # bar masquerade as the page, which in turn pushed the real body colour
    # into the "card surface" slot and cascaded into a phantom sidebar and a
    # missed navigation bar.
    # The reliable invariant is the right-hand gutter: content is inset from
    # it in every layout observed, a left sidebar never occupies it, and an
    # app bar or bottom bar is excluded by restricting to the body band.
    # Sampling the whole central band instead reads mostly *card* on a
    # card-dense dashboard and reports the card fill as the page.
    body_y = list(range(int(H * 0.18), int(H * 0.88), max(1, H // 70))) \
        or [H // 2]
    margin_x = list(range(int(W * 0.955), W))
    bg = _mode_color(img, margin_x or [W - 1], body_y)

    # --- Sidebar. Two mechanisms, because real designs use both: a strip in
    # a different fill, or a strip in the SAME fill separated by a hairline
    # divider. Colour-only detection misses the second entirely, which is the
    # more common premium treatment.
    sidebar_w = 0
    col_bg = [_mode_color(img, [x], range(0, H, max(1, H // 50)))
              for x in range(0, min(W // 3, W))]
    if col_bg:
        first = col_bg[0]
        if not _near(first, bg, 6):
            run = 0
            for c in col_bg:
                if _near(c, first, 10):
                    run += 1
                else:
                    break
            if run > W * 0.08:
                sidebar_w = run

    if sidebar_w == 0:
        sidebar_w = _vertical_divider_x(img, bg)

    content_x0 = sidebar_w

    # --- Bottom navigation: a bottom strip distinct from the page background.
    nav_items = 0
    nav_h = 0
    strip = range(max(0, H - int(H * 0.16)), H)
    row_bg = [_mode_color(img, range(content_x0, W, max(1, W // 40)), [y]) for y in strip]
    if row_bg:
        last = row_bg[-1]
        if not _near(last, bg, 6):
            run = 0
            for c in reversed(row_bg):
                if _near(c, last, 10):
                    run += 1
                else:
                    break
            if run >= 3:
                nav_h = run
                ny0 = H - run
                # Count content clusters across the bar to estimate item count.
                colflag = []
                for x in range(content_x0, W):
                    hit = any(
                        not _near(img.get(x, y), last, 24)
                        for y in range(ny0, min(H, ny0 + run))
                    )
                    colflag.append(hit)
                clusters = _runs(colflag, max(2, W // 120))
                # An icon and its label are separate runs in the same column
                # band, and a wide label splits again. Merge runs whose gap is
                # much smaller than the median gap so one item counts once.
                if len(clusters) > 1:
                    gaps = sorted(clusters[i + 1][0] - clusters[i][1]
                                  for i in range(len(clusters) - 1))
                    med = gaps[len(gaps) // 2] if gaps else 0
                    merged = [list(clusters[0])]
                    for a, b in clusters[1:]:
                        if a - merged[-1][1] < max(2, med * 0.55):
                            merged[-1][1] = b
                        else:
                            merged.append([a, b])
                    clusters = merged
                nav_items = len(clusters)

    # --- Surface (card) colour: the dominant colour inside the content area
    # that is not the page background.
    inner_x = range(content_x0 + 2, W - 2, max(1, (W - content_x0) // 80))
    inner_y = range(int(H * 0.08), H - nav_h - 2, max(1, H // 80))
    hist = {}
    for y in inner_y:
        for x in inner_x:
            c = img.get(x, y)
            if _near(c, bg, 6):
                continue
            key = (c[0] // 6, c[1] // 6, c[2] // 6)
            e = hist.get(key)
            if e is None:
                hist[key] = [1, c[0], c[1], c[2]]
            else:
                e[0] += 1
                e[1] += c[0]
                e[2] += c[1]
                e[3] += c[2]
    if hist:
        n, r, g, b = max(hist.values(), key=lambda e: e[0])
        surface = (r // n, g // n, b // n)
    else:
        surface = bg

    # --- Card regions.
    #
    # A fixed colour tolerance cannot work here: a premium page background and
    # its cards are often only 8/255 apart (#F7F8FA vs #FFFFFF), so any
    # tolerance loose enough to absorb antialiasing also swallows the page and
    # flags the whole screen as one card. Classifying each pixel by which of
    # the two it is *nearer to* needs no threshold at all and separates them
    # cleanly however close they are.
    cards = []
    separation = dist2(bg, surface)

    def is_surface(x, y):
        c = img.get(x, y)
        return dist2(c, surface) < dist2(c, bg)

    if separation < 12:
        # Page and card are effectively the same colour; region detection
        # would be noise, so report nothing rather than invent boxes.
        xs_probe = []
        rowflag = []
    else:
        xs_probe = list(range(content_x0 + 1, W - 1,
                              max(1, (W - content_x0) // 90)))
        rowflag = []
        for y in range(0, H - nav_h):
            hits = sum(1 for x in xs_probe if is_surface(x, y))
            rowflag.append(hits > len(xs_probe) * 0.12)

    for (ry0, ry1) in _runs(rowflag, max(4, H // 60)):
        ys_probe = list(range(ry0, ry1, max(1, (ry1 - ry0) // 10)))
        colflag = []
        for x in range(content_x0, W):
            hits = sum(1 for y in ys_probe if is_surface(x, y))
            colflag.append(hits > len(ys_probe) * 0.4)
        for (cx0, cx1) in _runs(colflag, max(4, W // 40)):
            rx = content_x0 + cx0
            reg = (rx, ry0, cx1 - cx0, ry1 - ry0)
            rad = _corner_radius(img, reg, surface, bg)
            cards.append(Region(up(rx), up(ry0), up(reg[2]), up(reg[3]),
                                hexof(surface), up(rad)))

    cards = [c for c in cards if c.w > img_full.w * 0.04 and c.h > img_full.h * 0.02]

    # Column count = widest row's card count.
    bands = {}
    for c in cards:
        bands.setdefault(c.y // max(1, int(img_full.h * 0.05)), []).append(c)
    card_columns = max((len(v) for v in bands.values()), default=1)

    # --- Accent. A brand colour is often a tiny fraction of the pixels — one
    # button on a white page can be under 0.2% — so k-means centroids miss it
    # entirely. Histogramming only the saturated pixels finds it reliably.
    accent = _dominant_saturated(img, bg, surface)
    if accent is None:
        for e in palette:
            c = tuple(e["rgb"])
            if _near(c, bg, 18) or _near(c, surface, 18):
                continue
            accent = c
            break
    if accent is None:
        accent = (60, 90, 170)

    on_bg = (24, 24, 24) if luminance(bg) > 0.4 else (240, 240, 240)

    # The largest non-full-bleed region is the most representative card, and
    # its corner is the one a viewer reads as "the" radius. A median over all
    # regions is worse than it looks: dropping the zeros then indexing the
    # middle made a 2px design and a 15px design both report 10.
    body = sorted([c for c in cards if c.w < img_full.w * 0.97],
                  key=lambda c: -c.area)[:3]
    # Max rather than a single pick: a corner probe that happens to start
    # inside the fill reports 0, so one unlucky region would hide a rounded
    # design. A radius is never under-stated by this, only missed.
    radius = max((c.radius for c in body), default=12)

    # --- Outlined vs shadowed: a hairline shows up as a thin ring of colour
    # between page and card that is darker than both.
    outlined = True
    if cards:
        c0 = min(cards, key=lambda c: (c.y, c.x))
        px = int(c0.x / sx)
        py = int((c0.y + c0.h / 2) / sx)
        if 1 < px < W - 1 and 0 < py < H:
            edge = img.get(max(0, px - 1), py)
            outlined = contrast(edge, surface) > 1.06

    spec = DesignSpec(
        source=source,
        width=img_full.w,
        height=img_full.h,
        orientation="landscape" if img_full.w >= img_full.h else "portrait",
        background=hexof(bg),
        surface=hexof(surface),
        accent=hexof(accent),
        on_background=hexof(on_bg),
        palette=palette,
        radius=max(0, min(radius, 40)),
        gutter=up(max(4, int(W * 0.02))),
        has_sidebar=sidebar_w > 0,
        sidebar_width=up(sidebar_w),
        has_bottom_nav=nav_items >= 2,
        bottom_nav_items=nav_items if nav_items >= 2 else 0,
        has_app_bar=False,
        outlined_surfaces=outlined,
        cards=cards,
        card_columns=card_columns,
    )

    # --- Bottom nav style, inferred only from what is measurable.
    if spec.has_bottom_nav:
        if not _near(tuple(int(spec.surface[i:i + 2], 16) for i in (1, 3, 5)),
                     bg, 6) and nav_h < H * 0.10:
            spec.bottom_nav_style = "floatingPill"
        elif luminance(bg) < 0.2:
            spec.bottom_nav_style = "luxuryDark"
        else:
            spec.bottom_nav_style = "materialMinimal"

    spec.notes.append(
        "Colours, radii and regions are measured from pixels. Which region is "
        "a metric, a list or a panel is decided separately, from the text "
        "recognised inside it; any region with no readable text stays TODO."
    )
    if not cards:
        spec.notes.append(
            "No card-like regions found. The screenshot may use the same "
            "colour for page and cards, or be a photo rather than a UI."
        )
    return spec


def remeasure_surface(img: Image, regions, bg_hex: str, text_boxes=None):
    """Re-measure the card fill from regions found in the text layout.

    The pixel pass finds a card by its colour, so when it cannot separate card
    from page it reports whatever non-background colour is most common --
    usually a heading or an accent chip. One dark dashboard came back with a
    card surface of #B3C5FF, a pale blue that appears only in an icon.

    Once the text layout has told us *where* the cards are, the colour can be
    read directly from inside them. Pixels covered by text are skipped, since
    a label is not the surface it sits on.

    Returns `(hex, outlined, radius)`, or None when the regions carry no
    usable interior.
    """
    if not regions:
        return None
    bg = tuple(int(bg_hex.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4))
    boxes = [(t.x, t.y, t.right, t.bottom) for t in (text_boxes or [])]

    def is_text(x, y):
        for (x0, y0, x1, y1) in boxes:
            if x0 - 1 <= x <= x1 + 1 and y0 - 1 <= y <= y1 + 1:
                return True
        return False

    hist = {}
    for r in regions:
        if r.w < 8 or r.h < 8:
            continue
        xs = range(max(0, r.x + 2), min(img.w, r.x + r.w - 2), max(1, r.w // 24))
        ys = range(max(0, r.y + 2), min(img.h, r.y + r.h - 2), max(1, r.h // 12))
        for y in ys:
            for x in xs:
                if is_text(x, y):
                    continue
                c = img.get(x, y)
                key = (c[0] // 4, c[1] // 4, c[2] // 4)
                e = hist.get(key)
                if e is None:
                    hist[key] = [1, c[0], c[1], c[2]]
                else:
                    e[0] += 1
                    e[1] += c[0]
                    e[2] += c[1]
                    e[3] += c[2]
    if not hist:
        return None

    n, r_, g_, b_ = max(hist.values(), key=lambda e: e[0])
    surface = (r_ // n, g_ // n, b_ // n)

    # Cards the same colour as the page are genuinely borderless; anything
    # else is a real fill and should be reported as measured.
    if dist2(surface, bg) < 10:
        return hexof(bg), True, 0

    rad = 0
    for reg in sorted(regions, key=lambda c: -(c.w * c.h))[:3]:
        rad = max(rad, _corner_radius(img, (reg.x, reg.y, reg.w, reg.h), surface, bg))
    return hexof(surface), True, rad


def region_tone(img: Image, reg, bg_hex: str, surface_hex: str) -> str:
    """The tone of a card's icon chip, measured from its pixels.

    Metric tiles commonly colour-code their icon: green for revenue, amber for
    a rate that slipped, blue for everything else. Emitting one neutral chip
    for every card loses a distinction the reference is actually making, and
    inventing a colour per label would be fabrication. The chip is a small
    saturated patch near the card's leading edge, so it can simply be read.

    Returns a MagicTone name, or "" when no chip is distinguishable.
    """
    bg = tuple(int(bg_hex.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4))
    sf = tuple(int(surface_hex.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4))

    x0 = max(0, reg.x + 2)
    x1 = min(img.w, reg.x + max(12, int(reg.w * 0.22)))
    y0 = max(0, reg.y + 2)
    y1 = min(img.h, reg.y + max(12, int(reg.h * 0.6)))
    if x1 <= x0 or y1 <= y0:
        return ""

    best, best_sat = None, 0.0
    for y in range(y0, y1, max(1, (y1 - y0) // 24)):
        for x in range(x0, x1, max(1, (x1 - x0) // 24)):
            c = img.get(x, y)
            if dist2(c, bg) < 120 or dist2(c, sf) < 120:
                continue
            sat = saturation(c)
            if sat > best_sat:
                best_sat, best = sat, c

    # Below this the patch is grey: a monochrome chip, not a coded one.
    if best is None or best_sat < 0.18:
        return ""

    r, g, b = (v / 255.0 for v in best)
    mx, mn = max(r, g, b), min(r, g, b)
    if mx == mn:
        return ""
    if mx == r:
        hue = (60 * ((g - b) / (mx - mn)) + 360) % 360
    elif mx == g:
        hue = 60 * ((b - r) / (mx - mn)) + 120
    else:
        hue = 60 * ((r - g) / (mx - mn)) + 240

    if hue < 20 or hue >= 330:
        return "danger"
    if hue < 50:
        return "warning"
    if hue < 160:
        return "success"
    if hue < 250:
        return "info"
    return "accent"


def icon_rail_count(img: Image, strip_w: int, bg_hex: str) -> int:
    """Number of destinations in an icon-only navigation rail.

    A collapsed rail carries no text, so OCR reports nothing and the rail is
    dropped entirely -- a tablet screenshot generates a screen with no
    navigation at all. The icons themselves are still countable: each is a
    band of non-background pixels separated by empty rows.

    This returns a COUNT only. The icons are not identified and no labels are
    invented from them; the caller is expected to mark the destinations as
    unread.
    """
    if strip_w < 24 or strip_w > img.w * 0.25:
        return 0
    bg = tuple(int(bg_hex.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4))

    xs = list(range(2, max(3, strip_w - 2), max(1, strip_w // 20)))
    rows = []
    for y in range(0, img.h):
        hit = sum(1 for x in xs if dist2(img.get(x, y), bg) > 400)
        rows.append(hit >= 2)

    # An icon is a few pixels tall at minimum; anything shorter is antialiasing.
    bands = _runs(rows, max(4, img.h // 160))
    # Ignore bands in the top and bottom eighths: a brand mark and an avatar
    # sit there and are not destinations.
    lo, hi = img.h * 0.12, img.h * 0.88
    bands = [(a, b) for (a, b) in bands if a >= lo and b <= hi]
    return len(bands)


def detect_media_regions(img: Image, reg, bg_hex: str, surface_hex: str,
                         text_boxes=(), max_regions: int = 4):
    """Non-text visual blocks inside a region: icons, images, charts.

    Everything the pipeline emits so far comes from text or from flat colour.
    A screenshot also contains blocks that are neither -- an avatar, a
    thumbnail, a sparkline -- and ignoring them silently leaves holes in the
    generated screen with nothing to say about them.

    This locates such blocks and measures them. It does NOT identify them: no
    icon is named, no image is sourced, no chart is reconstructed. Each is
    reported with its measured bounds and a coarse kind, so the generated code
    can leave an honest placeholder of the right size instead of either
    inventing content or pretending the area is empty.

    `kind` is one of "icon", "image" or "chart":
      icon   small and roughly square
      chart  wide, with few distinct colours -- axes and a plot
      image  anything else large enough to matter
    """
    bg = tuple(int(bg_hex.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4))
    sf = tuple(int(surface_hex.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4))
    boxes = [(t.x, t.y, t.right, t.bottom) for t in text_boxes]

    x0, y0 = max(0, reg.x), max(0, reg.y)
    x1, y1 = min(img.w, reg.x + reg.w), min(img.h, reg.y + reg.h)
    if x1 - x0 < 12 or y1 - y0 < 12:
        return []

    step = max(1, min(x1 - x0, y1 - y0) // 60)

    def interesting(x, y):
        for (bx0, by0, bx1, by1) in boxes:
            if bx0 - 2 <= x <= bx1 + 2 and by0 - 2 <= y <= by1 + 2:
                return False
        c = img.get(x, y)
        return dist2(c, bg) > 500 and dist2(c, sf) > 500

    # Rows carrying non-text, non-surface pixels, then columns within them.
    rows = []
    xs = list(range(x0, x1, step))
    for y in range(y0, y1, step):
        hits = sum(1 for x in xs if interesting(x, y))
        rows.append(hits >= 2)

    out = []
    for (ra, rb) in _runs(rows, 2):
        ry0, ry1 = y0 + ra * step, y0 + rb * step
        ys = list(range(ry0, min(ry1 + step, y1), step))
        cols = []
        for x in range(x0, x1, step):
            hits = sum(1 for y in ys if interesting(x, y))
            cols.append(hits >= 2)
        for (ca, cb) in _runs(cols, 2):
            cx0, cx1 = x0 + ca * step, x0 + cb * step
            w, h = cx1 - cx0, ry1 - ry0
            if w < 10 or h < 10:
                continue

            shades = set()
            for yy in range(ry0, ry1, max(1, h // 8)):
                for xx in range(cx0, cx1, max(1, w // 8)):
                    c = img.get(xx, yy)
                    shades.add((c[0] // 24, c[1] // 24, c[2] // 24))

            aspect = w / max(h, 1)
            if max(w, h) <= 56 and 0.6 <= aspect <= 1.7:
                kind = "icon"
            elif aspect >= 1.8 and len(shades) <= 6:
                kind = "chart"
            else:
                kind = "image"
            out.append({"kind": kind, "x": cx0, "y": ry0, "w": w, "h": h,
                        "shades": len(shades)})

    out.sort(key=lambda r: -(r["w"] * r["h"]))
    return out[:max_regions]


# A card can be far wider than the text in it -- a contact row holds a name
# at the left and nothing else -- so growth is bounded by the image, not by
# the region, and the colour change is what actually stops the walk.
_SNAP_MAX_FRACTION = 0.95
# A snapped region this close to the full image in both axes is not a card.
_SNAP_RUNAWAY = 0.9
# A row counts as "still the card" when nearly all of it matches the fill.
_SNAP_MATCH = 0.82
# Tight on purpose. A white card on a #FAF8FE page differs by only 75 in
# squared distance; at the usual tolerance that reads as "same colour" and
# the walk would run straight across the page and merge every card into one.
# UI fills are flat, so a few units per channel is enough slack.
_SNAP_TOLERANCE = 48


def _hex_to_rgb(h: str):
    h = h.lstrip("#")
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


def snap_regions_to_surface(img: Image, regions, bg_hex: str):
    """Grow text-derived regions out to the edges of the card they sit in.

    Regions recovered from text are tight around the text, because text is
    all they were derived from. A real card is that text plus its padding,
    so every such region is systematically too small and region IoU is
    capped far below what the layout actually deserves. Measured on the
    holdout set: the one layout whose cards the colour detector found
    scored a mean IoU of 1.000, while the text-derived ones scored 0.27 to
    0.37.

    So: sample the fill just outside the text, then walk each edge outward
    while the pixels there still look like that fill, and stop at the first
    row or column that does not. A region whose fill matches the page
    background has no card to snap to and is left alone.
    """
    bg = _hex_to_rgb(bg_hex)
    out = []
    for reg in regions:
        out.append(_snap_one(img, reg, bg))
    return out


def _row_matches(img: Image, y: int, x0: int, x1: int, fill) -> bool:
    if y < 0 or y >= img.h:
        return False
    x0, x1 = max(0, x0), min(img.w - 1, x1)
    if x1 <= x0:
        return False
    hits = total = 0
    step = max(1, (x1 - x0) // 24)
    for x in range(x0, x1 + 1, step):
        total += 1
        if dist2(img.get(x, y), fill) <= _SNAP_TOLERANCE:
            hits += 1
    return total > 0 and hits / total >= _SNAP_MATCH


def _col_matches(img: Image, x: int, y0: int, y1: int, fill) -> bool:
    if x < 0 or x >= img.w:
        return False
    y0, y1 = max(0, y0), min(img.h - 1, y1)
    if y1 <= y0:
        return False
    hits = total = 0
    step = max(1, (y1 - y0) // 24)
    for y in range(y0, y1 + 1, step):
        total += 1
        if dist2(img.get(x, y), fill) <= _SNAP_TOLERANCE:
            hits += 1
    return total > 0 and hits / total >= _SNAP_MATCH


def _interior_fill(img: Image, reg):
    """The card colour behind the text, as the most common pixel inside.

    Sampling one point above the region looked simpler and was wrong: in a
    stack of cards, a few pixels above the text is the gap between two of
    them, so every card after the first read the page colour and refused to
    snap. Inside the region the fill is the majority and the glyphs are the
    minority, so the mode is the fill whatever the text does.
    """
    counts: dict = {}
    sample: dict = {}
    step_x = max(1, reg.w // 16)
    step_y = max(1, reg.h // 16)
    for y in range(reg.y, min(img.h, reg.y + reg.h), step_y):
        if y < 0:
            continue
        for x in range(reg.x, min(img.w, reg.x + reg.w), step_x):
            if x < 0:
                continue
            # Bucketed so antialiasing does not split one fill into many,
            # but the value returned is a real pixel from the winning
            # bucket. Returning the bucket centre instead moved white from
            # 255 to 252, which is close enough to a near-white page to
            # look like the background and switched snapping off entirely.
            rgb = img.get(x, y)
            key = (rgb[0] >> 2, rgb[1] >> 2, rgb[2] >> 2)
            counts[key] = counts.get(key, 0) + 1
            sample.setdefault(key, rgb)
    if not counts:
        return None
    return sample[max(counts, key=lambda k: counts[k])]


def _snap_one(img: Image, reg, bg):
    fill = _interior_fill(img, reg)
    if fill is None:
        return reg

    max_dx = int(img.w * _SNAP_MAX_FRACTION)
    max_dy = int(img.h * _SNAP_MAX_FRACTION)

    # Inclusive bounds throughout: top and left are the first row and column
    # of the card, bottom and right the last.
    top = reg.y
    bottom = reg.y + reg.h - 1
    left = reg.x
    right = reg.x + reg.w - 1

    # An edge counts as found only when the pixels actually changed. Running
    # into the image border is not a card edge, and neither is running out
    # of budget: a region sitting on a page of its own colour, with no card
    # around it at all, would otherwise "snap" to the whole screen. A card
    # on a same-coloured page is still handled, because its hairline border
    # is a colour change like any other -- which is what makes the minimal
    # preset's white-on-white panels work.
    while reg.y - top < max_dy and top > 0:
        if not _row_matches(img, top - 1, left, right, fill):
            break
        top -= 1

    while bottom - (reg.y + reg.h - 1) < max_dy and bottom < img.h - 1:
        if not _row_matches(img, bottom + 1, left, right, fill):
            break
        bottom += 1

    while reg.x - left < max_dx and left > 0:
        if not _col_matches(img, left - 1, top, bottom, fill):
            break
        left -= 1

    while right - (reg.x + reg.w - 1) < max_dx and right < img.w - 1:
        if not _col_matches(img, right + 1, top, bottom, fill):
            break
        right += 1

    # A card may legitimately run to the edge of the screenshot, so hitting
    # the border is allowed. What is not a card is a region that swallowed
    # most of the image: that happens when the "fill" is simply the page and
    # there was never a card to find, and it is rejected on size rather than
    # on how the walk ended.
    grew_w = (right - left + 1) >= img.w * _SNAP_RUNAWAY
    grew_h = (bottom - top + 1) >= img.h * _SNAP_RUNAWAY
    if grew_w and grew_h:
        return reg

    return Region(
        x=left,
        y=top,
        w=max(1, right - left + 1),
        h=max(1, bottom - top + 1),
        fill=reg.fill,
        radius=reg.radius,
    )