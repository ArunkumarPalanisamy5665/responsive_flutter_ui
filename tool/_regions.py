"""Region discovery from text layout, for screens with no card fill.

The colour-based detector in `_analyze` finds a card by asking which pixels are
nearer to the card fill than to the page. That works whenever a card has its
own fill, and fails completely when it does not: on a borderless design the
most common non-background colour is a heading, a divider or an accent chip,
so the detector chases text and collapses the page into one region.

This module ignores colour. It recovers structure from where the text is NOT,
using a recursive XY-cut: project the text boxes onto an axis, find the gaps
wide enough to read as deliberate separation rather than line spacing, split
there, and recurse on the other axis. XY-cut is a standard document-layout
decomposition from the 1980s page-segmentation literature; this is an original
implementation of it, written against our own TextLine type.

It is a fallback, not a replacement. When the colour detector finds real
cards, those are better: they carry a true fill and a measured corner radius,
which text layout cannot supply.
"""

from __future__ import annotations

from dataclasses import dataclass


@dataclass
class TextRegion:
    """A region inferred from the arrangement of text, not from pixels."""

    x: int
    y: int
    w: int
    h: int
    lines: list
    depth: int = 0

    @property
    def area(self) -> int:
        return self.w * self.h


def _bbox(lines):
    x0 = min(l.x for l in lines)
    y0 = min(l.y for l in lines)
    x1 = max(l.right for l in lines)
    y1 = max(l.bottom for l in lines)
    return x0, y0, x1 - x0, y1 - y0


def _spans(lines, axis: str):
    """Merged occupied intervals along an axis, low to high."""
    if axis == "y":
        raw = sorted((l.y, l.bottom) for l in lines)
    else:
        raw = sorted((l.x, l.right) for l in lines)
    merged = [list(raw[0])]
    for s, e in raw[1:]:
        if s <= merged[-1][1]:
            merged[-1][1] = max(merged[-1][1], e)
        else:
            merged.append([s, e])
    return merged


def _gap_list(lines, axis: str):
    """Every gutter between merged spans, as (size, midpoint)."""
    merged = _spans(lines, axis)
    out = []
    for i in range(len(merged) - 1):
        size = merged[i + 1][0] - merged[i][1]
        mid = (merged[i][1] + merged[i + 1][0]) // 2
        out.append((size, mid))
    return out


def _split_at(lines, axis: str, cuts):
    groups = [[] for _ in range(len(cuts) + 1)]
    for l in lines:
        pos = l.cy if axis == "y" else l.cx
        idx = 0
        while idx < len(cuts) and pos > cuts[idx]:
            idx += 1
        groups[idx].append(l)
    return [g for g in groups if g]


def _dominant_height(lines) -> float:
    """The height at which text stops being a label and becomes a value.

    A fixed fraction of the tallest line is too blunt. In one desktop band the
    values measured 34, 33, 31 and 25 while the labels measured 19 and below;
    at 0.8 of the tallest the 25px value was excluded, its tile merged into
    its neighbour, and a four-column row came out as three. Real type scales
    are not smooth, so the useful threshold is the widest proportional gap in
    the observed heights, not a percentage of the maximum.
    """
    heights = sorted({l.h for l in lines})
    if len(heights) < 2:
        return heights[0] if heights else 0.0

    total = len(lines)
    best_ratio, cut = 0.0, heights[-1]
    for i in range(len(heights) - 1):
        lo, hi = heights[i], heights[i + 1]
        if lo <= 0:
            continue
        # The dominant lines are a minority: one value per component against
        # its label and its badge. Without this the widest gap in one band was
        # 10px to 15px, at the very bottom of the range, which promoted every
        # delta badge to an anchor and split a four-column row into seven.
        above = sum(1 for l in lines if l.h >= hi)
        if above < 2 or above > total * 0.55:
            continue
        ratio = hi / lo
        if ratio > best_ratio:
            best_ratio, cut = ratio, hi
    if best_ratio < 1.15:
        # No usable tier boundary. Falling back to a fraction of the tallest
        # line is deliberate: returning the smallest height would make every
        # line an anchor, which splits a single tile into one column per line.
        return heights[-1] * 0.8
    return cut


def _split_x_by_pitch(lines, gap_x):
    """Split a row of repeated components by their left edges.

    The height-anchor method below needs the dominant line of every component
    to measure taller than the rest, and on a real grid it does not. In the
    catalog reference the same bold title in four identical tiles was
    recognised at 21, 15, 15 and 17 pixels; the 0.8-of-tallest fallback then
    admitted only two of them and three tiles came back as one region.

    Left edges do not jitter that way. A row of repeated components has its
    content left-aligned in each column, so the x positions cluster, and --
    this is what makes it safe -- the clusters sit at a regular pitch.

    Accepted only on strong evidence: at least three columns, a pitch that
    varies by under 15%, and the same number of lines in each. Two columns
    are deliberately not enough, because a single metric tile whose delta
    sits at its right edge also produces two x clusters, and treating that as
    a grid row would split one tile in half.
    """
    xs = sorted(l.x for l in lines)
    if len(xs) < 6:
        return None

    origins = []
    for x in xs:
        if not origins or x - origins[-1] > gap_x:
            origins.append(x)
    if len(origins) < 3:
        return None

    pitches = [b - a for a, b in zip(origins, origins[1:])]
    mean = sum(pitches) / len(pitches)
    if mean <= 0:
        return None
    spread = max(abs(p - mean) for p in pitches) / mean
    if spread > 0.15:
        return None

    tol = gap_x // 2
    groups = [[] for _ in origins]
    for l in lines:
        idx = 0
        for i, o in enumerate(origins):
            if o <= l.x + tol:
                idx = i
        groups[idx].append(l)
    if any(not g for g in groups):
        return None
    if len({len(g) for g in groups}) != 1:
        return None

    boxes = sorted(
        (min(l.x for l in g), max(l.right for l in g)) for g in groups
    )
    for i in range(len(boxes) - 1):
        if boxes[i][1] > boxes[i + 1][0]:
            return None
    return groups


def _split_x_by_gutter(lines, gap_x):
    """Split a band on vertical whitespace that runs its whole height.

    This is the x projection a classic XY-cut uses, with the guard that made
    it usable here. A plain "widest gap" cut fails on a metric tile, whose
    delta sits at the far right of its own tile with a wide gap before it;
    cutting there splits one tile into two. But a real column boundary is not
    just a gap, it is a gutter: nothing crosses it anywhere down the band.

    So a gap only counts when the columns it creates each span most of the
    band. The delta case produces a right-hand column one line tall and is
    rejected; a dashboard's main area beside its right rail produces two
    columns that both run the full height and is accepted. That asymmetric
    two-column shape is what the anchor method cannot see, because the two
    columns have no repeating pitch and no shared dominant height.
    """
    if len(lines) < 4:
        return None

    spans = sorted((l.x, l.right) for l in lines)
    merged = [list(spans[0])]
    for lo, hi in spans[1:]:
        if lo - merged[-1][1] > gap_x:
            merged.append([lo, hi])
        else:
            merged[-1][1] = max(merged[-1][1], hi)
    if len(merged) < 2:
        return None

    # A list's trailing text -- the "2m ago" beside each activity row --
    # forms its own full-height column and would otherwise be cut out of the
    # card it belongs to. A real column carries content; a trailing stamp is
    # a sliver. Anything narrower than a sixth of the band is folded back
    # into the column on its left rather than rejecting the whole split,
    # because the split itself is usually right.
    band = merged[-1][1] - merged[0][0]
    if band <= 0:
        return None
    keep = [merged[0]]
    for lo, hi in merged[1:]:
        if (hi - lo) < band * 0.15:
            keep[-1][1] = max(keep[-1][1], hi)
        else:
            keep.append([lo, hi])
    merged = keep
    if len(merged) < 2:
        return None

    groups = [[] for _ in merged]
    for l in lines:
        for i, (lo, hi) in enumerate(merged):
            if lo <= l.x <= hi:
                groups[i].append(l)
                break
    if any(not g for g in groups):
        return None

    top = min(l.y for l in lines)
    bottom = max(l.bottom for l in lines)
    height = bottom - top
    if height <= 0:
        return None
    for g in groups:
        reach = max(l.bottom for l in g) - min(l.y for l in g)
        if reach < height * 0.6:
            return None
    return groups


def _split_x_by_anchors(lines, gap_x):
    """Split a row of repeated components using their dominant text as anchors.

    Gap midpoints get this wrong on exactly the layout that matters most. In a
    row of metric tiles the delta sits at its own tile's right edge, which can
    leave it physically nearer the NEXT tile's value than to its own: the gap
    inside the tile measured 49px while the gap across the tile boundary
    measured 29px. Cutting at the wider gap therefore groups each delta with
    the wrong tile.

    The dominant line in each component -- the value, the title -- is reliably
    at the component's leading edge. Taking those as column origins and giving
    every other line to the nearest origin at or before it reconstructs the
    real boundaries, because content is left-aligned within a component.
    Returns None when the band does not look like repeated columns.
    """
    tall = sorted({l.x for l in lines if l.h >= _dominant_height(lines)})
    if len(tall) < 2:
        return None

    origins = []
    for a in tall:
        if not origins or a - origins[-1] > gap_x:
            origins.append(a)
    if len(origins) < 2:
        return None

    tol = gap_x // 2
    groups = [[] for _ in origins]
    for l in lines:
        idx = 0
        for i, o in enumerate(origins):
            if o <= l.x + tol:
                idx = i
        groups[idx].append(l)

    groups = [g for g in groups if g]
    if len(groups) < 2:
        return None

    # Reject a split that leaves columns overlapping: that means the band was
    # not a row of components after all.
    boxes = sorted((min(l.x for l in g), max(l.right for l in g)) for g in groups)
    for i in range(len(boxes) - 1):
        if boxes[i][1] > boxes[i + 1][0]:
            return None
    return groups


# How deep the other axis may be tried when the preferred one finds nothing.
# Strict alternation from the root left one enterprise dashboard as a single
# 55-line leaf: its first band needed a second horizontal cut, the x attempt
# found no columns, and the walk stopped. Allowing the fallback deeper is safe
# now that the gutter floor sits well above interior line spacing.
_FALLBACK_DEPTH = 9


def _try_y(lines, gap_y):
    gy = _gap_list(lines, "y")
    # A plain floor, with no reference to the widest gap in the cell. Scaling
    # the threshold to the largest gap present looked principled and was not:
    # one big expanse of empty space -- a header margin, a short page's tail --
    # raised the bar above the ordinary gutters between tiles, and a whole
    # dashboard body stayed a single region.
    cuts = [mid for size, mid in gy if size >= gap_y]
    if not cuts:
        return None
    groups = _split_at(lines, "y", cuts)
    return groups if len(groups) >= 2 else None


def _try_x(lines, gap_x):
    # A regular pitch is the strongest evidence a band is a row of repeated
    # components, and unlike text height it does not depend on the recogniser
    # measuring the same font the same way twice. It is deliberately hard to
    # satisfy, so when it does not fire the anchor method still decides.
    pitched = _split_x_by_pitch(lines, gap_x)
    if pitched is not None:
        return pitched
    gutter = _split_x_by_gutter(lines, gap_x)
    if gutter is not None:
        return gutter
    # Anchors are authoritative. When a cell has only one dominant line it is
    # a single component -- a value with its delta off to the right -- and
    # must not be split on x at all, however wide the gap between them looks.
    return _split_x_by_anchors(lines, gap_x)


@dataclass
class CutNode:
    """A node of the XY-cut decomposition.

    `axis` is the direction this node was split along -- "y" for a stack of
    rows, "x" for a side-by-side arrangement -- and is empty on a leaf. The
    tree is the layout hierarchy: flattening it to leaves, which is all the
    region list needs, throws away exactly the nesting Phase 2 wants back.
    """

    axis: str
    lines: list
    children: list
    depth: int

    @property
    def is_leaf(self) -> bool:
        return not self.children

    @property
    def bbox(self):
        return _bbox(self.lines)


def _cut_tree(lines, depth, max_depth, gap_y, gap_x, axis="y") -> CutNode:
    """Recursive XY-cut with strict axis alternation, keeping the tree.

    Alternation is what keeps a component intact. Allowing the same axis twice
    in a row means a band cut out of the page is immediately re-cut on its own
    interior spacing: the gap between a tile's delta and its value is smaller
    than the gap between tiles, but once a tile is alone in its band that gap
    becomes the largest one present, and it splits. Alternating forces the
    next question to be "does this band have columns?", which a single tile
    answers no to.

    Only the root may fall back to the other axis, so a page that begins with
    a sidebar rather than a row band is still decomposed.
    """
    if depth >= max_depth or len(lines) <= 1:
        return CutNode("", lines, [], depth)

    def run(which):
        return _try_y(lines, gap_y) if which == "y" else _try_x(lines, gap_x)

    other = "x" if axis == "y" else "y"
    groups = run(axis)
    used = axis
    if groups is None and depth <= _FALLBACK_DEPTH:
        groups = run(other)
        used = other

    if not groups:
        return CutNode("", lines, [], depth)

    nxt = "x" if used == "y" else "y"
    children = [
        _cut_tree(g, depth + 1, max_depth, gap_y, gap_x, nxt) for g in groups
    ]
    return CutNode(used, lines, children, depth)


def _leaves(node: CutNode):
    if node.is_leaf:
        return [(node.lines, node.depth)]
    out = []
    for c in node.children:
        out.extend(_leaves(c))
    return out


def discover(
    lines_in,
    page_w: int,
    page_h: int,
    exclude_below: int | None = None,
    exclude_left: int = 0,
    max_depth: int = 4,
    pad_ratio: float = 0.45,
):
    """Infer regions from text layout alone.

    `exclude_below` drops a bottom navigation strip, and `exclude_left` drops a
    sidebar; both would otherwise become regions of their own and crowd out the
    content. Returns regions in reading order.
    """
    lines = [
        l
        for l in lines_in
        if (exclude_below is None or l.cy < exclude_below) and l.cx >= exclude_left
    ]
    if len(lines) < 2:
        return []

    heights = sorted(l.h for l in lines)
    lh = heights[len(heights) // 2] or 12

    # A gutter is separation the designer intended. Line spacing inside a
    # paragraph runs well under one line height; the space between two cards
    # runs to several. 1.6x sits above the first and below the second across
    # the sample, and the horizontal threshold is wider because columns are
    # separated by more air than rows are.
    # 2.6 line heights. Swept against the 16-screenshot suite: below 2.2 the
    # gap inside a metric tile (value to delta) clears the bar and the delta
    # is torn off into its own region; from 2.6 upward every recovered tile
    # keeps its delta, orphaned fragments fall from 10 to 3, and the region
    # count settles. Measured, not guessed.
    gap_y = max(int(lh * 2.6), 10)
    gap_x = max(int(lh * 2.2), 16)

    leaves = _leaves(_cut_tree(lines, 0, max_depth, gap_y, gap_x))

    regions = []
    for group, depth in leaves:
        if not group:
            continue
        x, y, w, h = _bbox(group)
        # Grow each cell into the surrounding air so the region reads as a
        # card rather than hugging the glyphs.
        px = int(gap_x * pad_ratio)
        py = int(gap_y * pad_ratio)
        x = max(exclude_left, x - px)
        y = max(0, y - py)
        w = min(page_w - x, w + px * 2)
        h = min(page_h - y, h + py * 2)
        if w <= 0 or h <= 0:
            continue
        regions.append(
            TextRegion(x=x, y=y, w=w, h=h, lines=sorted(group, key=lambda l: (l.y, l.x)), depth=depth)
        )

    regions.sort(key=lambda r: (r.y, r.x))
    return regions


def discover_tree(
    lines_in,
    page_w: int,
    page_h: int,
    exclude_below: int | None = None,
    exclude_left: int = 0,
    max_depth: int = 4,
):
    """The XY-cut decomposition as a tree, for layout reconstruction.

    Shares every threshold with [discover], so the regions a caller gets from
    one are the leaves of the other.
    """
    lines = [
        l
        for l in lines_in
        if (exclude_below is None or l.cy < exclude_below) and l.cx >= exclude_left
    ]
    if len(lines) < 2:
        return None

    heights = sorted(l.h for l in lines)
    lh = heights[len(heights) // 2] or 12
    gap_y = max(int(lh * 2.6), 10)
    gap_x = max(int(lh * 2.2), 16)
    return _cut_tree(lines, 0, max_depth, gap_y, gap_x)


def merge_slivers(regions, page_w: int, min_lines: int = 1, min_w_ratio: float = 0.0):
    """Drop regions too small to be a component in their own right.

    A single stray word -- a breadcrumb, an icon transcribed as a letter --
    becomes a one-line region that is noise, not a card.
    """
    out = []
    for r in regions:
        if len(r.lines) < min_lines:
            continue
        if r.w < page_w * min_w_ratio:
            continue
        out.append(r)
    return out
