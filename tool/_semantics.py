"""Assign meaning to measured regions, using the recognised text.

Geometry alone can say "a 356x122 rounded rectangle sits at (17,163)". It
cannot say whether that is a metric tile, a list row or a form. Text makes the
difference decidable for the common cases:

  a metric tile   one visually dominant value, a quieter label beside or under
                  it, and often a signed delta in a corner
  a list          several rows of text at the same size, evenly spaced
  a panel         a heading at the top edge, content below it

Anything that does not fit one of those stays `unknown` and is emitted as a
placeholder, because guessing is worse than admitting ignorance.

Nothing here invents text. Every string on a Role comes from OCR, and roles
with no text are reported as such so the generator can mark them TODO.
"""

from __future__ import annotations

import re
from dataclasses import dataclass, field, asdict

import _analyze
import _ir
import _regions
from _analyze import Region

# "2 waiting", "12 new", "3 items": a count with its unit. These sit at a
# panel's trailing edge as a badge, never as its heading.
COUNT_BADGE_RE = re.compile(r"^\d{1,4}\s+[A-Za-z][A-Za-z ]{0,14}$")

# +12.4%  -0.3%  +48s  +1.2k  -12
DELTA_RE = re.compile(r"^[+−-]\s?\d+([.,]\d+)?\s?(%|s|ms|m|h|d|k|K|M)?$")
# Icon glyphs frequently transcribe as one or two digits. A short digit run is
# only trusted when it is the dominant text in its region.
SHORT_DIGITS_RE = re.compile(r"^\d{1,2}$")
CURRENCY_RE = re.compile(r"[$£€¥₹]")
NUMERICISH_RE = re.compile(r"^[^\w]*[\d.,]+\s*(%|s|ms|m|h|d|k|K|M|/\d+)?$")


@dataclass
class Element:
    """A region with a decided role and the text that justified it."""

    kind: str  # stat | list | panel | unknown
    x: int
    y: int
    w: int
    h: int
    radius: int
    value: str = ""
    label: str = ""
    delta: str = ""
    delta_tone: str = ""
    tone: str = ""
    caption: str = ""
    title: str = ""
    badge: str = ""
    clipped: list = field(default_factory=list)
    media: list = field(default_factory=list)
    items: list = field(default_factory=list)
    texts: list = field(default_factory=list)
    confidence: str = "measured"  # measured | partial | none
    why: str = ""

    def to_dict(self):
        return asdict(self)


@dataclass
class Semantics:
    elements: list = field(default_factory=list)
    title: str = ""
    subtitle: str = ""
    actions: list = field(default_factory=list)
    sections: list = field(default_factory=list)
    nav_labels: list = field(default_factory=list)
    region_source: str = "fill"
    has_bottom_nav: bool = False
    nav_placement: str = "bottom"
    nav_labels_measured: bool = True
    nav_sections: list = field(default_factory=list)
    ir: object = None

    def ir_dict(self):
        return self.ir.to_dict() if self.ir is not None else None
    app_bar_title: str = ""
    ocr_engine: str = "none"
    ocr_available: bool = False
    ocr_reason: str = ""
    notes: list = field(default_factory=list)

    def to_dict(self):
        d = asdict(self)
        d["elements"] = [
            e.to_dict() if isinstance(e, Element) else e for e in self.elements
        ]
        return d


def _clipped_texts(lines) -> list:
    """Lines that look cut off in the reference rather than genuinely lowercase.

    A screenshot often crops a card's text, and the recogniser faithfully
    reports what it can see: "orkspace create" for "...workspace create".
    Inventing the missing characters would be fabrication and dropping the
    line would lose real content, so the line is kept and flagged.

    Case alone is not enough -- plenty of real rows start lowercase. The
    reliable signal is geometric: a line missing its leading glyph begins
    about one character to the RIGHT of the column its siblings share, because
    the cut removed what would have sat at the margin. Measured on one
    reference, the intact rows started at x=358-360 and the two clipped rows
    at x=370 and x=373.
    """
    alpha = [l for l in lines if l.text and l.text[0].isalpha()]
    if len(alpha) < 3:
        return []

    # The shared left margin: the largest cluster of left edges, not the
    # minimum, which a wider sibling or a trailing action would distort.
    edges = sorted(l.x for l in alpha)
    best_cluster = []
    for e in edges:
        cluster = [v for v in edges if abs(v - e) <= 6]
        if len(cluster) > len(best_cluster):
            best_cluster = cluster
    if len(best_cluster) < 2:
        return []
    baseline = min(best_cluster)

    out = []
    for l in alpha:
        if not l.text[0].islower():
            continue
        shift = l.x - baseline
        # Between roughly half a character and two: less is the shared margin,
        # more is a different column.
        if 0.4 * l.h <= shift <= 2.5 * l.h:
            out.append(l.text)
    return out


def _tone_for_delta(text: str) -> str:
    t = text.strip()
    if t.startswith("+"):
        return "success"
    if t.startswith("-") or t.startswith("−"):
        return "danger"
    return "neutral"


def _dominant(lines):
    """The line a viewer reads first: tallest, ties broken by width."""
    return max(lines, key=lambda l: (l.h, l.w)) if lines else None


# A content card carries at least a label and a value, or a title and a row:
# two text lines. An icon chip carries none, and a button carries exactly one.
# The colour-fill detector cannot tell those apart -- on a page whose cards are
# nearly the same colour as the page it locks onto the one thing that *is*
# distinctly coloured, usually a filled button or an icon tile, and reports
# that as the whole card set. Screenshots 01, 03 and 05 each scored a
# meaningless region IoU this way: 03 reported four "cards" that were three
# 34x34 icon tiles and the Export button, and never saw the seven real white
# panels. Counting the text inside each box separates the two without assuming
# anything about colour.
_MIN_CARD_LINES = 2


def _lines_inside(reg, lines) -> list:
    return [
        l for l in lines
        if reg.x <= l.cx <= reg.x + reg.w and reg.y <= l.cy <= reg.y + reg.h
    ]


def content_cards(cards, lines) -> list:
    """The detected boxes that really look like content containers."""
    return [
        c for c in cards if len(_lines_inside(c, lines)) >= _MIN_CARD_LINES
    ]


def _classify_region(reg, lines) -> Element:
    rx, ry, rw, rh = reg.x, reg.y, reg.w, reg.h
    el = Element(kind="unknown", x=rx, y=ry, w=rw, h=rh, radius=reg.radius)
    el.texts = [l.text for l in lines]

    if not lines:
        el.confidence = "none"
        el.why = "no text recognised inside this region"
        return el

    # A signed token sitting away from the dominant text is a delta badge.
    deltas = [l for l in lines if DELTA_RE.match(l.text)]
    body = [l for l in lines if l not in deltas]
    if not body:
        body, deltas = lines, []

    value = _dominant(body)

    # Discard short digit runs that are not the dominant text: those are icon
    # glyphs the recogniser read as numerals.
    if value is not None:
        # Position separates the two things a short digit run can be. An icon
        # the recogniser read as numerals sits at the component's leading
        # edge; a count badge sits at its trailing edge. Dropping both lost
        # every badge, so only the leading ones go.
        body = [
            l
            for l in body
            if l is value
            or not (
                SHORT_DIGITS_RE.match(l.text)
                and l.h < value.h * 0.8
                and l.cx < rx + rw * 0.5
            )
        ]

    others = [l for l in body if l is not value]

    # --- list: several same-size rows, evenly stacked -----------------------
    if len(body) >= 4:
        hs = [l.h for l in body]
        if max(hs) <= min(hs) * 1.45:
            rows = sorted(body, key=lambda l: l.y)
            el.kind = "list"
            el.items = [l.text for l in rows]
            el.why = f"{len(rows)} rows of uniform text height"
            return el

    # --- stat: dominant value + quieter label -------------------------------
    if value is not None and others:
        below = [l for l in others if l.y >= value.y + value.h * 0.4]
        label_line = min(
            below or others, key=lambda l: (abs(l.y - value.bottom), l.x)
        )
        value_is_numeric = bool(
            NUMERICISH_RE.match(value.text) or CURRENCY_RE.search(value.text)
        )
        taller = value.h >= label_line.h * 1.35
        # A metric reports a quantity, so its value contains a digit. Without
        # this, a panel whose heading is simply larger than its body copy --
        # "Recent activity" over a paragraph -- was read as a metric whose
        # value was the heading.
        has_digit = any(ch.isdigit() for ch in value.text)
        # A metric's label sits under its value, or beside it. It never sits
        # well above it: when it appears to, the "value" is an icon the
        # recogniser read as digits and the "label" is unrelated text that
        # happened to share the region.
        label_above = label_line.bottom < value.y - label_line.h
        if (
            has_digit
            and not label_above
            and (taller or value_is_numeric)
            and len(body) <= 4
        ):
            el.kind = "stat"
            el.value = value.text
            el.label = label_line.text
            if deltas:
                d = deltas[0]
                el.delta = d.text
                el.delta_tone = _tone_for_delta(d.text)
            leftover = [
                l for l in others if l is not label_line and not SHORT_DIGITS_RE.match(l.text)
            ]
            if leftover:
                el.caption = leftover[0].text
            el.why = (
                f"value {value.text!r} is {value.h}px against label "
                f"{label_line.text!r} at {label_line.h}px"
                + (f", delta {el.delta!r}" if el.delta else "")
            )
            return el

    # --- panel: heading hugging the top edge --------------------------------
    top = min(body, key=lambda l: l.y)
    if top.y - ry <= max(18, rh * 0.22) and len(body) >= 2:
        # The heading and a count badge share the top row: the heading at the
        # leading edge, the badge trailing. Taking whichever happens to be a
        # pixel higher made "2 waiting" the title of a panel called "Queue".
        top_row = [l for l in body if abs(l.cy - top.cy) <= max(8, top.h * 0.6)]
        top_row.sort(key=lambda l: l.x)
        heading = top_row[0]
        for l in top_row[1:]:
            if COUNT_BADGE_RE.match(l.text) or SHORT_DIGITS_RE.match(l.text):
                el.badge = l.text
                break
        el.kind = "panel"
        el.title = heading.text
        rest = [l for l in sorted(body, key=lambda l: l.y)
                if l is not heading and l.text != el.badge]
        el.items = [l.text for l in rest]
        el.clipped = _clipped_texts(rest)
        el.why = (
            f"heading {heading.text!r} at the top edge, {len(el.items)} line(s) "
            f"below" + (f", badge {el.badge!r}" if el.badge else "")
        )
        return el

    # --- single label, nothing else -----------------------------------------
    if len(body) == 1:
        el.kind = "stat" if NUMERICISH_RE.match(body[0].text) else "panel"
        if el.kind == "stat":
            el.value = body[0].text
            el.label = ""
            el.confidence = "partial"
            el.why = f"single numeric line {body[0].text!r}; no label found"
        else:
            el.title = body[0].text
            el.confidence = "partial"
            el.why = f"single line {body[0].text!r}; no further structure"
        if deltas:
            el.delta = deltas[0].text
            el.delta_tone = _tone_for_delta(el.delta)
        return el

    el.confidence = "partial"
    el.why = f"{len(body)} line(s) but no recognised arrangement"
    return el


def derive(spec, ocr, img=None) -> Semantics:
    """Combine a measured DesignSpec with OCR output.

    Order matters. Navigation is identified first, because it is the one band
    whose meaning does not depend on knowing where the cards are. Regions come
    second, from pixel fill when the page has real cards and from text layout
    when it does not. The page heading is read last, from whatever sits above
    the first region.
    """
    sem = Semantics(
        ocr_engine=ocr.engine,
        ocr_available=ocr.available,
        ocr_reason=ocr.reason,
    )

    if not ocr.available:
        sem.notes.append(
            "No OCR backend, so no label, heading or navigation text could be "
            "read. Every string in the generated file is a placeholder. "
            "Run `python3 tool/_ocr.py --check` to see why."
        )
        for c in spec.cards:
            sem.elements.append(
                Element(
                    kind="unknown",
                    x=c.x,
                    y=c.y,
                    w=c.w,
                    h=c.h,
                    radius=c.radius,
                    confidence="none",
                    why="OCR unavailable",
                )
            )
        # Still build an IR. A consumer should get the same shape of answer
        # whether or not text could be read; only the contents differ.
        sem.ir = _ir.build(spec, sem)
        return sem

    claimed = set()
    header_lines = []

    # --- 1. Navigation -----------------------------------------------------
    nav_top = spec.height
    has_nav = spec.has_bottom_nav
    if not has_nav and _looks_like_nav_row(ocr, spec):
        # The fill-based detector finds a navigation bar by its strip colour.
        # A bar painted in the page colour has no strip to find, so the labels
        # would otherwise be left in the body and become regions of their own.
        has_nav = True
        sem.notes.append(
            "A bottom navigation bar was not visible by colour, but the "
            "bottom row of text reads as destinations; treating it as one."
        )
    if has_nav:
        # The nav strip is the BOTTOM-MOST row of text, not everything below a
        # fixed fraction of the height: a section heading sitting just above
        # the bar would otherwise be read as a destination.
        tail = [l for l in ocr.lines if l.cy > spec.height * 0.78]
        rows = _group_rows(tail)
        nav = rows[-1] if rows else []
        nav = [l for l in nav if not SHORT_DIGITS_RE.match(l.text)]
        span = (max(l.right for l in nav) - min(l.x for l in nav)) if nav else 0
        if len(nav) >= 2 and span >= spec.width * 0.45:
            sem.nav_labels = [l.text for l in sorted(nav, key=lambda l: l.x)]
            nav_top = min(l.y for l in nav) - 4
            for l in rows[-1]:
                claimed.add(id(l))
        else:
            sem.notes.append(
                "A bottom navigation bar was measured but its labels could not "
                "be read; destination names are placeholders."
            )

    # A sidebar painted in the page colour has no strip to measure, so the
    # pixel pass reports none. Its destinations still form an unmistakable
    # shape in the text: a narrow left column of short labels running down
    # most of the page, separated from the content by a clear gutter.
    side_w = spec.sidebar_width
    if not side_w:
        side_w = _text_sidebar_width(ocr, spec)
        if side_w:
            sem.notes.append(
                f"No sidebar was visible by colour, but the text forms a "
                f"{side_w}px left column of short labels; treating it as side "
                f"navigation."
            )

    # A collapsed rail has icons but no text. Count them so the screen at
    # least gets navigation; the labels stay explicitly unread.
    if not sem.nav_labels and side_w and img is not None:
        side_lines = [l for l in ocr.lines if l.cx < side_w]
        readable = [
            l for l in side_lines
            if not SHORT_DIGITS_RE.match(l.text) and len(l.text) > 2
        ]
        if len(readable) < 2:
            count = _analyze.icon_rail_count(img, side_w, spec.background)
            if 2 <= count <= 8:
                sem.nav_labels = [f"Item {i + 1}" for i in range(count)]
                sem.nav_sections = [""] * count
                sem.nav_placement = "side"
                sem.nav_labels_measured = False
                has_nav = True
                for l in side_lines:
                    claimed.add(id(l))
                sem.notes.append(
                    f"An icon-only rail {side_w}px wide was measured with "
                    f"{count} destination(s). The icons were NOT identified and "
                    f"the labels are placeholders, not text read from the image."
                )

    # A sidebar carries destinations too. They were being dropped: excluded
    # from the body as chrome, but never read as navigation, so a desktop
    # screenshot produced a screen with no navigation at all.
    if not sem.nav_labels and side_w:
        side = [
            l for l in ocr.lines
            if l.cx < side_w and id(l) not in claimed
        ]
        rows = _group_rows(side)
        # A side navigation usually opens with the product's own name above
        # the first group heading. That is branding, not a destination.
        first_heading = next(
            (i for i, r in enumerate(rows)
             if _dominant(r).text.strip().isupper()
             and len(_dominant(r).text.split()) <= 2),
            None,
        )
        if first_heading:
            for r in rows[:first_heading]:
                claimed.add(id(_dominant(r)))
            rows = rows[first_heading:]

        labels, sections, current = [], [], ""
        for row in rows:
            head = _dominant(row)
            text = head.text.strip()
            if SHORT_DIGITS_RE.match(text) or len(text) > 24:
                continue
            # An all-caps run is a group heading in a side navigation, not a
            # destination; AdaptiveNavigationDestination takes it as `section`.
            if text.isupper() and len(text.split()) <= 2:
                current = text.title()
                continue
            labels.append(text)
            sections.append(current)
            claimed.add(id(head))
        if len(labels) >= 2:
            sem.nav_labels = labels
            sem.nav_sections = sections
            sem.nav_placement = "side"
            has_nav = True
            sem.notes.append(
                f"Side navigation read from the {side_w}px sidebar: "
                f"{len(labels)} destination(s)."
            )

    body = [l for l in ocr.lines if id(l) not in claimed and l.cy < nav_top]

    # --- 2. Regions --------------------------------------------------------
    cards = sorted(
        content_cards(spec.cards, ocr.lines), key=lambda c: (c.y, c.x)
    )
    regions = list(cards)
    sem.region_source = "fill"
    cut_tree = None

    if len(cards) < 2:
        # The fill-based detector needs a card colour distinct from the page.
        # On a borderless design there is none, so it latches onto whatever
        # non-background colour is most common -- a heading, a divider, an
        # accent chip -- and collapses the screen into one region. Text layout
        # does not depend on colour at all, so it still recovers the structure.
        found = _regions.discover(
            body,
            spec.width,
            spec.height,
            exclude_below=nav_top,
            exclude_left=side_w,
        )
        cut_tree = _regions.discover_tree(
            body,
            spec.width,
            spec.height,
            exclude_below=nav_top,
            exclude_left=side_w,
        )
        if len(found) >= 2:
            regions = [
                Region(
                    x=t.x, y=t.y, w=t.w, h=t.h,
                    fill=spec.background, radius=spec.radius,
                )
                for t in found
            ]
            sem.region_source = "text"
            if img is not None:
                # Text-derived boxes hug the text. The card they sit in is
                # that text plus its padding, so every box is systematically
                # too small until it is grown out to the fill's real edges.
                regions = _analyze.snap_regions_to_surface(
                    img, regions, spec.background
                )
                measured = _analyze.remeasure_surface(
                    img, regions, spec.background, body
                )
                if measured:
                    surface_hex, outlined, radius = measured
                    if surface_hex != spec.surface:
                        sem.notes.append(
                            f"Card fill re-measured from inside the recovered "
                            f"regions: {spec.surface} -> {surface_hex}. The "
                            f"pixel pass had picked the most common non-page "
                            f"colour, which on this image is not a surface."
                        )
                        spec.surface = surface_hex
                    if radius:
                        spec.radius = radius
                    spec.outlined_surfaces = outlined
            sem.notes.append(
                f"No distinct card fill was found ({len(cards)} region(s) by "
                f"colour), so {len(regions)} region(s) were recovered from the "
                "text layout instead. Their bounds are inferred from where the "
                "text is, not measured from an edge, and the corner radius is "
                "the page default rather than a measurement."
            )

    # --- 3. Classify -------------------------------------------------------
    pad = -2 if sem.region_source == "fill" else 2
    for r in regions:
        inside = [l for l in ocr.within(r.x, r.y, r.w, r.h, pad)
                  if id(l) not in claimed]
        for l in inside:
            claimed.add(id(l))
        # One classification path for both region sources. A second inline
        # copy here silently skipped the media measurement on every
        # colour-detected screen.
        sem.elements.append(_classify_with_tone(spec, img, r, inside))

    free = [l for l in ocr.lines if id(l) not in claimed and l.cy < nav_top]

    # --- 4. Header ---------------------------------------------------------
    # With text-derived regions every body line already belongs to a region,
    # so the heading is a region rather than leftover text: the topmost one
    # that holds the page's largest type and no metric value.
    if sem.region_source == "text" and sem.elements:
        top = sem.elements[0]
        # Not "the region with the largest type": a metric value is usually
        # the biggest text on a dashboard, so that test picks a stat tile.
        # The heading is the topmost region that is not reporting a number.
        # A heading band is small. Without a size guard the lift happily
        # promoted a region holding most of the page -- one dashboard ended up
        # with a four-icon header and a single card -- because it merely sat
        # at the top and was not a metric.
        compact = top.h <= spec.height * 0.22 and len(top.texts) <= 6
        if top.y <= spec.height * 0.18 and top.kind != "stat" and top.texts and compact:
            sem.elements.pop(0)
            inside = ocr.within(top.x, top.y, top.w, top.h, 2)
            header_lines.extend(inside)
            _read_header(sem, _group_rows(inside), spec)

    if not sem.title:
        first_y = sem.elements[0].y if sem.elements else int(spec.height * 0.25)
        header = sorted(
            # Left of the sidebar edge is navigation chrome, not the page
            # heading: without this the sidebar's "WORKSPACE" label was read
            # as a header action on every desktop reference.
            [
                l for l in free
                if l.bottom <= first_y + 4 and l.cx >= side_w
            ],
            key=lambda l: (l.y, l.x),
        )
        if header:
            header_lines.extend(header)
            _read_header(sem, _group_rows(header), spec)
            for row in _group_rows(header):
                for l in row:
                    claimed.add(id(l))
            free = [l for l in free if id(l) not in claimed]

    # --- 5. Sections -------------------------------------------------------
    first_y = sem.elements[0].y if sem.elements else int(spec.height * 0.25)
    # A sidebar's own destinations are navigation, not page sections. They sit
    # left of the content, so excluding that column keeps "ANALYZE" and the
    # rail's labels out of the section list.
    rest = [
        l
        for l in free
        if l.bottom > first_y + 4
        and l.cy < nav_top
        and l.cx >= side_w
    ]
    for row in _group_rows(sorted(rest, key=lambda l: (l.y, l.x))):
        head = _dominant(row)
        # A lone one-or-two digit run outside any region is an icon the
        # recogniser read as numerals, not a section heading.
        if SHORT_DIGITS_RE.match(head.text) and len(row) == 1:
            continue
        action = [l.text for l in row if l is not head]
        sem.sections.append(
            {"title": head.text, "action": action[0] if action else "", "y": head.y}
        )

    if has_nav and sem.nav_labels:
        if len(sem.nav_labels) != spec.bottom_nav_items:
            sem.notes.append(
                f"Navigation: geometry counted {spec.bottom_nav_items} item(s), "
                f"OCR read {len(sem.nav_labels)} label(s) "
                f"({', '.join(sem.nav_labels)}). Using the labels."
            )

    sem.has_bottom_nav = has_nav

    # The layout hierarchy. On the text path it is the XY-cut tree, which is
    # the decomposition the regions were taken from; on the fill path there is
    # no tree, so the elements are arranged flat and collapsed.
    header_ids = {id(l) for l in header_lines}
    sem.ir = _ir.build(
        spec,
        sem,
        cut=_prune(cut_tree, header_ids) if cut_tree is not None else None,
        classify=lambda box, lines: _classify_with_tone(
            spec, img,
            Region(x=box[0], y=box[1], w=box[2], h=box[3],
                   fill=spec.background, radius=spec.radius),
            lines,
        ),
    )

    unknown = sum(1 for e in sem.elements if e.kind == "unknown")
    if unknown:
        sem.notes.append(
            f"{unknown} of {len(sem.elements)} region(s) could not be "
            "classified and are emitted as placeholders."
        )
    return sem


def _classify_with_tone(spec, img, region, lines):
    """Classify a region and, for a metric, read its icon chip colour.

    The IR is built from a fresh classification rather than from the flat
    element list, so anything measured onto those elements has to be measured
    here too -- otherwise the tone reaches the summary and never the code.
    """
    el = _classify_region(region, lines)
    if img is None:
        return el
    if el.kind == "stat":
        el.tone = _analyze.region_tone(img, region, spec.background, spec.surface)
    elif el.kind == "unknown":
        # A region with no text is not necessarily empty. Measuring what is
        # actually there lets the generated code leave a placeholder of the
        # right size and say what it is, instead of an unexplained gap.
        el.media = _analyze.detect_media_regions(
            img, region, spec.background, spec.surface, lines
        )
        if el.media:
            kinds = ", ".join(
                f"{m['kind']} {m['w']}x{m['h']}" for m in el.media
            )
            el.why = (
                f"no text, but {len(el.media)} non-text block(s) measured: "
                f"{kinds}. Their content was not identified."
            )
    return el


def _prune(cut, drop_ids):
    """Remove lines already consumed by the header from the cut tree."""
    if cut is None:
        return None
    lines = [l for l in cut.lines if id(l) not in drop_ids]
    if not lines:
        return None
    children = [c for c in (_prune(c, drop_ids) for c in cut.children) if c]
    return _regions.CutNode(cut.axis if children else "", lines, children, cut.depth)


def _text_sidebar_width(ocr, spec) -> int:
    """Width of a left navigation column inferred from text alone, else 0.

    Strict, because mistaking the first column of a two-column page for
    navigation would delete content: the column must be narrow, hold several
    short labels, run down a good part of the page, and be separated from
    everything else by a gutter wider than the text inside it.
    """
    if spec.width < 700:
        return 0  # a phone has no room for a side rail
    limit = spec.width * 0.24
    left = [l for l in ocr.lines if l.right <= limit]
    rest = [l for l in ocr.lines if l.right > limit]
    if len(left) < 3 or not rest:
        return 0

    rows = _group_rows(left)
    if len(rows) < 3:
        return 0
    if not all(
        len(_dominant(r).text) <= 24 and len(_dominant(r).text.split()) <= 3
        for r in rows
    ):
        return 0

    span = max(l.bottom for l in left) - min(l.y for l in left)
    if span < spec.height * 0.3:
        return 0

    edge = max(l.right for l in left)
    gutter = min(l.x for l in rest) - edge
    if gutter < 24:
        return 0
    return int(edge + gutter / 2)


def _looks_like_nav_row(ocr, spec) -> bool:
    """Whether the bottom row of text reads as navigation destinations.

    Deliberately strict, because promoting an ordinary row to navigation would
    delete real content: several short labels, spread across most of the
    width, hugging the bottom edge.
    """
    tail = [l for l in ocr.lines if l.cy > spec.height * 0.88]
    if len(tail) < 3:
        return False
    rows = _group_rows(tail)
    if not rows:
        return False
    row = [l for l in rows[-1] if not SHORT_DIGITS_RE.match(l.text)]
    if len(row) < 3:
        return False
    span = max(l.right for l in row) - min(l.x for l in row)
    if span < spec.width * 0.6:
        return False
    return all(len(l.text) <= 14 and len(l.text.split()) <= 2 for l in row)


# A header action is a button label: one or two words on a control. A
# sentence is the page subtitle, and listing it as an action produced a
# header with an OutlinedButton whose label was the whole description.
_ACTION_MAX_WORDS = 3
_ACTION_MAX_CHARS = 24

# The recogniser sometimes reads a leading glyph as a stray token, e.g. the
# filter icon came back as "#F Filters". One non-word character plus at most
# one letter, followed by a space, is noise rather than part of the label.
# Matched against a leading one- or two-character token before a capital.
# Stripped only when the token is not plain ASCII text, so "My Account"
# keeps its "My" while "#F Filters" and "Ü Export" lose their glyph.
_GLYPH_PREFIX = re.compile(r"^(\S{1,2})\s+(?=[A-Z0-9$])")
_ASCII_WORD = re.compile(r"^[A-Za-z0-9]+$")


def _is_action_label(text: str) -> bool:
    return (
        len(text.split()) <= _ACTION_MAX_WORDS
        and len(text) <= _ACTION_MAX_CHARS
    )


def _strip_glyph(text: str) -> str:
    m = _GLYPH_PREFIX.match(text)
    if m and not _ASCII_WORD.match(m.group(1)):
        return text[m.end():]
    return text


def _add_action(sem, text: str) -> None:
    cleaned = _strip_glyph(text).strip()
    if cleaned and _is_action_label(cleaned) and cleaned not in sem.actions:
        sem.actions.append(cleaned)


def _read_header(sem, rows, spec):
    """Fill title, subtitle and actions from the grouped heading rows."""
    if not rows:
        return
    title_line = _dominant(rows[0])
    if title_line is not None:
        sem.title = title_line.text
        for l in rows[0]:
            if l is not title_line:
                _add_action(sem, l.text)
    for row in rows[1:]:
        for l in row:
            # Prose is the subtitle, not a button. It used to reach the
            # action list whenever anything else shared its row -- a sidebar
            # section label was enough -- and the generator then emitted it
            # as a button label.
            if not _is_action_label(l.text):
                if not sem.subtitle and len(l.text.split()) >= 3:
                    sem.subtitle = l.text
                continue
            _add_action(sem, l.text)
    if spec.has_app_bar and sem.title:
        sem.app_bar_title = sem.title


def _group_rows(lines, tol: int = 14):
    """Group lines that share a baseline into rows, left to right."""
    rows = []
    for l in sorted(lines, key=lambda l: (l.y, l.x)):
        for row in rows:
            if abs(row[0].cy - l.cy) <= tol:
                row.append(l)
                break
        else:
            rows.append([l])
    for row in rows:
        row.sort(key=lambda l: l.x)
    rows.sort(key=lambda r: r[0].y)
    return rows
