"""A typed, hierarchical intermediate representation of a screen layout.

The pipeline used to go straight from a flat list of regions to a flat
`SmartGrid`, which meant every screenshot produced the same shape regardless
of how it was actually arranged. The XY-cut already discovers the hierarchy --
it splits a page into bands, then each band into columns, recursively -- but
that tree was being thrown away and only its leaves kept.

This module keeps it. A `CutNode` split along "y" is a Column, a split along
"x" is a Row, and a leaf is whatever classification says it is. On top of that
sit the parts the cut cannot see on its own: the screen, its navigation, its
header and its sidebar.

The IR is deliberately one dataclass with a `kind` tag and a `props` bag
rather than a class per node type. Every consumer walks it generically, the
serialisation is a plain dict, and a node kind can be added without touching
the walkers. `validate()` carries the typing that matters: which kinds may
contain which.
"""

from __future__ import annotations

from dataclasses import dataclass, field

# Container kinds hold children; leaf kinds carry content.
CONTAINERS = {"screen", "header", "sidebar", "section", "row", "column", "grid", "card"}
LEAVES = {"text", "image", "icon", "navigation", "unsupported"}
KINDS = CONTAINERS | LEAVES

# What may appear directly inside what. "screen" is the only root.
ALLOWED_CHILDREN = {
    "screen": {"header", "sidebar", "navigation", "section", "row", "column", "grid",
               "card", "text", "unsupported"},
    "header": {"text", "row", "column", "icon", "image", "unsupported"},
    "sidebar": {"navigation", "text", "column", "unsupported"},
    "section": {"row", "column", "grid", "card", "text", "unsupported"},
    "row": {"row", "column", "grid", "card", "text", "image", "icon", "section",
            "unsupported"},
    "column": {"row", "column", "grid", "card", "text", "image", "icon", "section",
               "unsupported"},
    "grid": {"card", "text", "image", "unsupported"},
    "card": {"text", "image", "icon", "row", "column", "unsupported"},
}


@dataclass
class IRNode:
    kind: str
    x: int = 0
    y: int = 0
    w: int = 0
    h: int = 0
    children: list = field(default_factory=list)
    props: dict = field(default_factory=dict)
    note: str = ""

    # ----------------------------------------------------------- structure
    @property
    def is_leaf(self) -> bool:
        return self.kind in LEAVES

    def add(self, node):
        if node is not None:
            self.children.append(node)
        return self

    def walk(self):
        yield self
        for c in self.children:
            yield from c.walk()

    def count(self, kind: str) -> int:
        return sum(1 for n in self.walk() if n.kind == kind)

    def depth(self) -> int:
        return 1 + max((c.depth() for c in self.children), default=0)

    # --------------------------------------------------------- serialising
    def to_dict(self):
        d = {"kind": self.kind, "x": self.x, "y": self.y, "w": self.w, "h": self.h}
        if self.props:
            d["props"] = dict(self.props)
        if self.note:
            d["note"] = self.note
        if self.children:
            d["children"] = [c.to_dict() for c in self.children]
        return d

    @staticmethod
    def from_dict(d):
        return IRNode(
            kind=d["kind"],
            x=d.get("x", 0),
            y=d.get("y", 0),
            w=d.get("w", 0),
            h=d.get("h", 0),
            props=dict(d.get("props", {})),
            note=d.get("note", ""),
            children=[IRNode.from_dict(c) for c in d.get("children", [])],
        )

    def outline(self, indent: int = 0) -> str:
        """A readable tree, for reports and test failure messages."""
        label = self.kind
        p = self.props
        for key in ("text", "label", "title", "role"):
            if p.get(key):
                label += f" {p[key]!r}"
                break
        if self.kind == "grid":
            label += f" x{len(self.children)}"
        line = "  " * indent + label
        return "\n".join(
            [line] + [c.outline(indent + 1) for c in self.children]
        )


def validate(node: IRNode, path: str = "screen") -> list:
    """Structural problems with a tree, as a list of messages."""
    problems = []
    if node.kind not in KINDS:
        problems.append(f"{path}: unknown kind {node.kind!r}")
        return problems
    if node.is_leaf and node.children:
        problems.append(f"{path}: {node.kind} is a leaf but has children")
        return problems
    allowed = ALLOWED_CHILDREN.get(node.kind, set())
    for i, c in enumerate(node.children):
        where = f"{path}>{node.kind}[{i}]"
        if c.kind not in allowed:
            problems.append(f"{where}: {node.kind} may not contain {c.kind}")
        problems.extend(validate(c, where))
    return problems


# --------------------------------------------------------------- building


def _text(line_text: str, role: str, x=0, y=0, w=0, h=0) -> IRNode:
    return IRNode("text", x, y, w, h, props={"text": line_text, "role": role})


def _card_from_element(el) -> IRNode:
    """An Element from the semantic pass becomes a card node."""
    props = {"variant": el.kind}
    for key in ("label", "value", "delta", "delta_tone", "tone", "caption",
                "title", "badge"):
        v = getattr(el, key, "")
        if v:
            props[key] = v
    if getattr(el, "items", None):
        props["items"] = list(el.items)
    if getattr(el, "clipped", None):
        props["clipped"] = list(el.clipped)
    node = IRNode("card", el.x, el.y, el.w, el.h, props=props, note=el.why)
    if el.kind == "unknown":
        media = list(getattr(el, "media", []) or [])
        if media:
            # Measured, not identified: the node records what is there and how
            # big it is, and the generator reserves exactly that space.
            first = media[0]
            node.kind = {"icon": "icon", "chart": "image"}.get(
                first["kind"], "image"
            )
            node.props = {
                "measured": first["kind"],
                "width": first["w"],
                "height": first["h"],
                "count": len(media),
                "identified": False,
            }
            node.note = el.why
        else:
            node.kind = "unsupported"
            node.props = {"reason": el.why or "no text recognised"}
    return node


def _homogeneous_cards(children) -> bool:
    """True when every child is a card of the same variant."""
    if len(children) < 3:
        return False
    if any(c.kind != "card" for c in children):
        return False
    variants = {c.props.get("variant") for c in children}
    return len(variants) == 1


def _group_runs(children, parent_kind):
    """Replace each run of >=3 consecutive same-variant cards with a grid.

    Grouping the whole child list only works when every sibling matches, which
    on a real screen they rarely do: four metric tiles followed by an activity
    panel is one run and one leftover, not a failure to be a grid. Runs keep
    the tiles responsive without dragging the panel in with them.
    """
    out = []
    run = []

    def flush():
        if len(run) >= 3:
            out.append(IRNode(
                "grid",
                min(c.x for c in run), min(c.y for c in run),
                max(c.x + c.w for c in run) - min(c.x for c in run),
                max(c.y + c.h for c in run) - min(c.y for c in run),
                children=list(run),
                props={"balanced": True, "items": len(run)},
                note=f"{len(run)} consecutive cards of the same kind, laid out "
                     f"as a responsive grid rather than a fixed "
                     f"{'column' if parent_kind == 'column' else 'row'}",
            ))
        else:
            out.extend(run)
        run.clear()

    for c in children:
        variant = c.props.get("variant") if c.kind == "card" else None
        if run and (c.kind != "card" or run[0].props.get("variant") != variant):
            flush()
        if c.kind == "card":
            run.append(c)
        else:
            flush()
            out.append(c)
    flush()
    return out


def _cards_of(node):
    """The cards a sibling contributes to a grid run, or None.

    A grid of cards contributes its cards; a bare card contributes itself; a
    row made only of those contributes everything inside it. Anything else
    ends the run.
    """
    if node.kind == "card":
        return [node]
    if node.kind == "grid" and all(c.kind == "card" for c in node.children):
        return list(node.children)
    if node.kind == "row" and node.children:
        out = []
        for c in node.children:
            part = _cards_of(c)
            if part is None:
                return None
            out.extend(part)
        return out
    return None


# A catalog page is one grid that happens to wrap, but the cut sees it as
# three bands and the generator then emitted three SmartGrids stacked on top
# of each other. Each sized its own columns independently, so twelve tiles
# that are four across in the reference came out three across in three
# separate blocks, and region IoU fell to 0.03. Rejoining the run restores
# the single grid the page actually is.
_MERGE_MIN_CARDS = 6
_MERGE_VARIANT_SHARE = 0.75


def _merge_grid_runs(children):
    out = []
    run = []          # the sibling nodes in the current run
    run_cards = []    # every card they contribute

    def flush():
        if len(run) >= 2 and len(run_cards) >= _MERGE_MIN_CARDS:
            counts = {}
            for c in run_cards:
                key = c.props.get("variant")
                counts[key] = counts.get(key, 0) + 1
            dominant = max(counts.values())
            if dominant >= len(run_cards) * _MERGE_VARIANT_SHARE:
                out.append(IRNode(
                    "grid",
                    min(c.x for c in run_cards),
                    min(c.y for c in run_cards),
                    max(c.x + c.w for c in run_cards)
                    - min(c.x for c in run_cards),
                    max(c.y + c.h for c in run_cards)
                    - min(c.y for c in run_cards),
                    children=list(run_cards),
                    props={"balanced": True, "items": len(run_cards)},
                    note=f"{len(run_cards)} cards of the same kind spread "
                         f"over {len(run)} bands of the screenshot, rejoined "
                         f"into one responsive grid",
                ))
                run.clear()
                run_cards.clear()
                return
        out.extend(run)
        run.clear()
        run_cards.clear()

    for child in children:
        cards = _cards_of(child)
        if cards is None:
            flush()
            out.append(child)
        else:
            run.append(child)
            run_cards.extend(cards)
    flush()
    return out


def _collapse(node: IRNode) -> IRNode:
    """Simplify a freshly built tree.

    Three rewrites, in order:
      * a row or column with one child is replaced by that child, because the
        cut produces such nodes whenever a band held a single component;
      * a run of sibling cards becomes a grid, so the generator can lay them
        out responsively instead of locking them to the reference's own
        column count;
      * nested rows inside rows (and columns inside columns) are flattened,
        since alternation guarantees they carry no extra meaning.
    """
    node.children = [_collapse(c) for c in node.children]

    if node.kind in ("row", "column") and len(node.children) == 1:
        only = node.children[0]
        if only.kind != "text":
            return only

    if node.kind == "column":
        node.children = _merge_grid_runs(node.children)

    if node.kind in ("row", "column"):
        node.children = _group_runs(node.children, node.kind)
        if len(node.children) == 1 and node.children[0].kind == "grid":
            return node.children[0]

    flattened = []
    for c in node.children:
        if c.kind == node.kind and c.kind in ("row", "column"):
            flattened.extend(c.children)
        else:
            flattened.append(c)
    node.children = flattened
    return node


def from_cut(cut, classify) -> IRNode:
    """Turn a CutNode tree into IR, using `classify(bbox, lines)` for leaves."""
    if cut is None:
        return IRNode("column")
    x, y, w, h = cut.bbox
    if cut.is_leaf:
        return _card_from_element(classify((x, y, w, h), cut.lines))
    kind = "column" if cut.axis == "y" else "row"
    node = IRNode(kind, x, y, w, h)
    for c in cut.children:
        node.add(from_cut(c, classify))
    return node


def _is_action_like(node) -> bool:
    """A short caption with no value: a button, not a component."""
    if node.kind != "card":
        return False
    if node.props.get("value") or node.props.get("items"):
        return False
    text = node.props.get("title") or node.props.get("label") or ""
    return bool(text) and len(text) <= 24 and len(text.split()) <= 3


def _lift_actions(body, header, screen):
    """Move leading action-like cards into the header.

    Loops, and accepts a lone card as well as a row of them. A toolbar does
    not always survive the cut as one band: on one desktop reference "Filters"
    and "Export" landed in different bands, so lifting only the first row left
    "Export" behind as a full-width card across the top of the page.
    """
    if header is None or body.kind != "column":
        return
    lifted = 0
    while body.children and lifted < 4:
        first = body.children[0]
        if first.kind == "row" and first.children and all(
            _is_action_like(c) for c in first.children
        ):
            group = first.children
        elif _is_action_like(first):
            group = [first]
        else:
            break
        for c in group:
            label = c.props.get("title") or c.props.get("label") or ""
            header.add(IRNode("icon", c.x, c.y, c.w, c.h, props={"action": label}))
            lifted += 1
        body.children.pop(0)


def build(spec, sem, cut=None, classify=None) -> IRNode:
    """Assemble the full screen IR.

    `cut` is the XY-cut tree when regions came from text layout. On the
    fill-based path there is no cut tree -- the regions came from pixels --
    so the elements are arranged as a single column, which `_collapse` then
    promotes to a grid when they are homogeneous.
    """
    screen = IRNode(
        "screen", 0, 0, spec.width, spec.height,
        props={"region_source": getattr(sem, "region_source", "fill")},
    )

    if getattr(spec, "has_sidebar", False) and spec.sidebar_width:
        screen.add(
            IRNode("sidebar", 0, 0, spec.sidebar_width, spec.height,
                   props={"width": spec.sidebar_width},
                   note="measured as a distinct strip or divider in the image")
        )

    nav_labels = list(getattr(sem, "nav_labels", []) or [])
    if nav_labels or getattr(sem, "has_bottom_nav", False):
        screen.add(
            IRNode("navigation", 0, 0, spec.width, 0,
                   props={"destinations": nav_labels,
                          "sections": list(getattr(sem, "nav_sections", []) or []),
                          "placement": getattr(sem, "nav_placement", "bottom")})
        )

    if sem.title or sem.subtitle or sem.actions:
        header = IRNode("header", 0, 0, spec.width, 0)
        if sem.title:
            header.add(_text(sem.title, "headlineSmall"))
        if sem.subtitle:
            header.add(_text(sem.subtitle, "bodyMedium"))
        for a in list(sem.actions)[:3]:
            header.add(IRNode("icon", props={"action": a}))
        screen.add(header)

    if cut is not None and classify is not None:
        body = _collapse(from_cut(cut, classify))
        # Toolbar actions sit in their own band, so the cut hands them back as
        # a row of tiny cards directly under the heading rather than as part
        # of it. Left there they render as empty cards above the content.
        header_node = next((c for c in screen.children if c.kind == "header"), None)
        _lift_actions(body, header_node, screen)
        screen.add(body)
    else:
        column = IRNode("column", 0, 0, spec.width, spec.height)
        for el in sem.elements:
            column.add(_card_from_element(el))
        screen.add(_collapse(column))

    for s in list(getattr(sem, "sections", []) or [])[:3]:
        section = IRNode("section", 0, s.get("y", 0), spec.width, 0,
                         props={"title": s["title"], "action": s.get("action", "")})
        screen.add(section)

    return screen
