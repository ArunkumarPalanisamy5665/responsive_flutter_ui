"""Turns a measured DesignSpec (plus recognised text) into Flutter source
using magic_adaptive_ui.

A note on which recognised strings reach the output, because the distinction
matters more than anything else in this file:

  STATIC CHROME  — page titles, section headings, metric labels, navigation
                   destinations, button captions. These are part of the design.
                   They are emitted verbatim.
  LIVE DATA      — metric values, deltas, list rows. These belong to the
                   running application. Pasting a number read off a screenshot
                   into a dashboard is how a demo ends up shipping "$48,260"
                   to every user. They are emitted as named placeholder
                   constants, grouped at the top of the state class, each
                   marked for binding.

Anything OCR could not resolve stays an explicit TODO rather than a guess.
"""
from __future__ import annotations

import colorsys
import re


def _sat(hexstr: str) -> float:
    h = hexstr.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return colorsys.rgb_to_hsv(r, g, b)[1]


# `monochrome` describes the ACCENT, not the surfaces. premiumSaaS has
# deliberately neutral surfaces but keeps a chroma accent, so marking it
# monochrome here made every blue-accented dashboard match `minimal`.
PRESETS = {
    "premiumSaaS": dict(outlined=True, radius=(10, 20), monochrome=False),
    "modernFintech": dict(outlined=False, radius=(16, 30), monochrome=False),
    "luxuryMinimal": dict(outlined=True, radius=(0, 6), monochrome=True),
    "modern": dict(outlined=False, radius=(14, 30), monochrome=False),
    "enterprise": dict(outlined=False, radius=(2, 12), monochrome=False),
    "minimal": dict(outlined=True, radius=(2, 12), monochrome=True),
    "premium": dict(outlined=False, radius=(10, 22), monochrome=False),
}


def pick_preset(spec) -> str:
    """Scores each preset against the measured radius, surface treatment and
    accent chroma.

    Chroma carries more weight than it might appear to: radius alone is a weak
    signal near a boundary (11px sits between two presets), whereas a clearly
    saturated accent rules out the deliberately near-monochrome presets
    outright. Without this, a blue-accented dashboard matches `minimal`.
    """
    accent_sat = _sat(spec.accent)
    best, best_score = "premiumSaaS", -1e9
    for name, p in PRESETS.items():
        score = 0.0
        lo, hi = p["radius"]
        if lo <= spec.radius <= hi:
            score += 3
        else:
            score -= min(abs(spec.radius - lo), abs(spec.radius - hi)) * 0.25
        score += 2.5 if p["outlined"] == spec.outlined_surfaces else -2.5
        if p["monochrome"] and accent_sat > 0.20:
            score -= 4.0
        elif p["monochrome"] and accent_sat <= 0.10:
            score += 1.5
        if score > best_score:
            best, best_score = name, score
    return best


def _dart_color(hexstr: str) -> str:
    return "Color(0xFF%s)" % hexstr.lstrip("#").upper()


def _dart_str(s: str) -> str:
    """A single-quoted Dart literal. OCR text is untrusted input."""
    out = s.replace("\\", "\\\\").replace("'", "\\'").replace("$", "\\$")
    out = out.replace("\n", " ").replace("\r", " ")
    return "'" + out + "'"


# Icons are chosen from the label's own wording, never from the screenshot's
# glyph shapes: the recogniser reports what a glyph looked like as text, which
# is not enough to identify an icon. A keyword match is honest about being a
# guess and is trivially overridden.
_ICON_WORDS = [
    (("revenue", "sales", "income", "earning", "payment", "price", "cost"), "payments"),
    (("user", "customer", "member", "people", "audience", "subscriber"), "group_outlined"),
    (("session", "time", "duration", "average", "avg"), "schedule"),
    (("conversion", "rate", "ratio", "percent"), "percent"),
    (("order", "purchase", "cart", "checkout"), "shopping_cart_outlined"),
    (("view", "visit", "traffic", "impression", "click"), "visibility_outlined"),
    (("growth", "trend", "performance", "analytics", "metric"), "trending_up"),
    (("balance", "wallet", "fund", "account"), "account_balance_wallet_outlined"),
    (("task", "todo", "ticket", "issue", "job"), "checklist"),
    (("message", "inbox", "mail", "chat", "comment"), "inbox_outlined"),
    (("file", "document", "report", "invoice"), "description_outlined"),
    (("alert", "error", "warning", "incident"), "warning_amber_outlined"),
    (("storage", "data", "database", "usage"), "storage_outlined"),
]

_NAV_ICON_WORDS = [
    (("home", "overview", "dashboard", "summary"), "space_dashboard_outlined", "space_dashboard"),
    (("search", "explore", "browse", "discover", "find"), "search_outlined", "search"),
    (("catalog", "product", "item", "shop", "store"), "grid_view_outlined", "grid_view"),
    (("report", "analytic", "stat", "insight", "chart"), "bar_chart_outlined", "bar_chart"),
    (("inbox", "message", "mail", "chat", "notification"), "inbox_outlined", "inbox"),
    (("saved", "favorite", "favourite", "bookmark", "wishlist"), "bookmark_outline", "bookmark"),
    (("profile", "account", "me", "user", "setting"), "person_outline", "person"),
    (("design", "style", "theme", "brush", "palette"), "palette_outlined", "palette"),
    (("activity", "feed", "history", "recent", "log"), "history_outlined", "history"),
    (("calendar", "schedule", "event", "booking"), "calendar_today_outlined", "calendar_today"),
    (("library", "collection", "folder"), "folder_outlined", "folder"),
]


def _icon_for(label: str, default: str = "insights") -> str:
    low = label.lower()
    for words, icon in _ICON_WORDS:
        if any(w in low for w in words):
            return icon
    return default


def _nav_icons(label: str):
    low = label.lower()
    for words, outline, filled in _NAV_ICON_WORDS:
        if any(w in low for w in words):
            return outline, filled
    return "circle_outlined", "circle"


def _ident(label: str, used: set, suffix: str = "") -> str:
    """A lowerCamelCase Dart identifier derived from a label."""
    parts = re.findall(r"[A-Za-z0-9]+", label) or ["value"]
    head = parts[0].lower()
    name = head + "".join(p.capitalize() for p in parts[1:]) + suffix
    if not name[0].isalpha():
        name = "v" + name
    base, n = name, 2
    while name in used:
        name = f"{base}{n}"
        n += 1
    used.add(name)
    return name


def _tone_const(tone: str) -> str:
    return {
        "success": "MagicTone.success",
        "danger": "MagicTone.danger",
        "warning": "MagicTone.warning",
        "info": "MagicTone.info",
        "accent": "MagicTone.accent",
    }.get(tone, "MagicTone.neutral")


def _indent(text: str, spaces: int) -> str:
    pad = " " * spaces
    return "\n".join(pad + l if l.strip() else l for l in text.splitlines())



def _column_pitch(elements) -> int:
    """Left-edge spacing between cards that share a row, or 0.

    Measured per row and taken as the median across rows, so one odd band
    cannot set the grid's column width for the whole screen.
    """
    rows: list = []
    for el in sorted(elements, key=lambda e: (e.y, e.x)):
        placed = False
        for row in rows:
            if abs(row[0].y - el.y) <= max(row[0].h, el.h) * 0.5:
                row.append(el)
                placed = True
                break
        if not placed:
            rows.append([el])

    gaps: list = []
    for row in rows:
        if len(row) < 2:
            continue
        row.sort(key=lambda e: e.x)
        gaps.extend(b.x - a.x for a, b in zip(row, row[1:]))

    gaps = sorted(g for g in gaps if g > 0)
    if not gaps:
        return 0
    return int(gaps[len(gaps) // 2])


def generate(spec, class_name: str, sem=None, knobs=None) -> str:
    knobs = dict(knobs or {})
    preset = pick_preset(spec)
    cols = max(1, spec.card_columns)
    n_cards = len(spec.cards)

    elements = list(getattr(sem, "elements", []) or [])
    ocr_on = bool(getattr(sem, "ocr_available", False))

    # SmartGrid's column count follows minItemWidth, so this must come from
    # the card width actually measured in the image. A formula over the screen
    # width put two 163px columns where the reference has one 356px card.
    widths = sorted(c.w for c in spec.cards) or [0]
    measured_w = widths[len(widths) // 2]
    if measured_w < 120:
        # On a page whose cards share the page colour there are no detected
        # fills to measure, and the formula below then guessed. The regions
        # recovered from text are tight around the text, so their width is
        # not the card width either -- but the distance from one card's left
        # edge to the next one's is, because that pitch is the card plus its
        # gutter. The catalog reference laid out three columns instead of
        # four for exactly this reason.
        measured_w = _column_pitch(elements) or measured_w
    if measured_w >= 120:
        min_item = max(140, measured_w - 8)
    else:
        min_item = max(160, int(spec.width / max(cols, 1) * 0.42))
    # Capped. The measurement is honest about the reference, but a reference
    # is one viewport: a 356px card measured on a 390px phone would otherwise
    # force a desktop window to lay out three columns where four fit. The cap
    # is above half a phone's width, so a phone still gets a single column.
    min_item = min(min_item, 300)

    # ------------------------------------------------------------ IR walk
    ir = getattr(sem, "ir", None)
    min_item = int(knobs.get("min_item", min_item))
    emitter = _Emitter(spec, min_item, knobs)
    body_parts: list = []
    if ir is not None:
        for child in ir.children:
            if child.kind in ("navigation", "sidebar", "header"):
                continue  # emitted as scaffold chrome, not page content
            dart = emitter.emit(child)
            if dart:
                if body_parts:
                    body_parts.append(
                        "const MagicGapBox(height: %d),"
                        % knobs.get("section_gap", 24)
                    )
                body_parts.append(dart + ",")
    used = emitter.used
    fields = emitter.fields
    body_cards = _indent("\n".join(body_parts), 16)
    if not body_parts:
        body_cards = _indent(
            "// No content regions were reconstructed from the reference.", 16
        )

    # -------------------------------------------------------------- header
    header = ""
    title = getattr(sem, "title", "") if sem else ""
    subtitle = getattr(sem, "subtitle", "") if sem else ""
    actions = list(getattr(sem, "actions", []) or []) if sem else []
    if title or subtitle or actions:
        bits = []
        if title:
            # FluidText, not Text with a pre-resolved style. A style read via
            # Theme.of(context) here is resolved in the context ABOVE
            # MagicAdaptiveApp, so it never sees the viewport-adjusted theme
            # and the heading stays phone-sized on a desktop. FluidText reads
            # the theme in its own build, below the engine.
            bits.append(
                "FluidText(\n"
                "  %s,\n"
                "  role: FluidTextRole.headlineSmall,\n"
                ")," % _dart_str(title)
            )
        if subtitle:
            if bits:
                bits.append("const MagicGapBox(height: 4),")
            bits.append(
                "FluidText(\n"
                "  %s,\n"
                "  role: FluidTextRole.bodyMedium,\n"
                "  color: Theme.of(context).colorScheme.onSurfaceVariant,\n"
                ")," % _dart_str(subtitle)
            )
        head_col = (
            "Column(\n"
            "  crossAxisAlignment: CrossAxisAlignment.start,\n"
            "  children: <Widget>[\n%s\n  ],\n"
            ")" % _indent("\n".join(bits), 4)
        )
        if actions:
            btns = "\n".join(
                "      OutlinedButton.icon(\n"
                "        // TODO: wire this action.\n"
                "        onPressed: () {},\n"
                "        icon: Icon(Icons.%s),\n"
                "        label: Text(%s),\n"
                "      )," % (_icon_for(a, "tune"), _dart_str(a))
                for a in actions[:3]
            )
            # A plain Row here is a trap: on a phone the action buttons take
            # their intrinsic width first and starve the Expanded title, which
            # then wraps to one character per line. SmartFlex measures the
            # width it is actually given and becomes a Column when the title
            # and the actions cannot share a line; the inner Wrap keeps the
            # buttons from overflowing once they are on their own row.
            header = (
                "SmartFlex(\n"
                "  collapseBreakpoint: 560,\n"
                "  gap: 12,\n"
                "  crossAxisAlignment: CrossAxisAlignment.start,\n"
                "  children: <Widget>[\n"
                "    SmartFlexItem(\n"
                "      flex: 3,\n"
                "      child: %s,\n"
                "    ),\n"
                "    SmartFlexItem(\n"
                "      child: Wrap(\n"
                "        spacing: 8,\n"
                "        runSpacing: 8,\n"
                "        children: <Widget>[\n"
                "%s\n"
                "        ],\n"
                "      ),\n"
                "    ),\n"
                "  ],\n"
                "),\n"
                "const MagicGapBox(height: 20),"
            ) % (_indent(head_col, 6).lstrip(), _indent(btns, 4))
        else:
            header = head_col + ",\nconst MagicGapBox(height: 20),"
        header = _indent(header, 16)

    # ------------------------------------------------------------- sections
    sections = ""
    sec_list = list(getattr(sem, "sections", []) or []) if sem else []
    if sec_list:
        parts = []
        for s in sec_list[:3]:
            trailing = (
                "\n    TextButton(\n"
                "      // TODO: wire this action.\n"
                "      onPressed: () {},\n"
                "      child: Text(%s),\n"
                "    )," % _dart_str(s["action"])
                if s.get("action")
                else ""
            )
            # A heading with no detected content emits the heading only.
            # Dropping an empty placeholder card here is deliberate: a
            # "TODO: section content" panel is visual noise that has to be
            # deleted by hand, and it makes the generated screen look unfinished
            # in exactly the place a reviewer looks first.
            parts.append(
                "const MagicGapBox(height: 24),\n"
                "Row(\n"
                "  children: <Widget>[\n"
                "    Expanded(\n"
                "      child: FluidText(\n"
                "        %s,\n"
                "        role: FluidTextRole.titleMedium,\n"
                "      ),\n"
                "    ),%s\n"
                "  ],\n"
                "),\n"
                "// Content for this section was not detected in the reference;\n"
                "// move the existing subtree for it here.\n" % (
                    _dart_str(s["title"]), trailing)
            )
        sections = _indent("\n".join(parts), 16)

    # ------------------------------------------------------------------ nav
    nav = ""
    nav_labels = list(getattr(sem, "nav_labels", []) or []) if sem else []
    nav_source = (
        "labels read from the screenshot"
        if getattr(sem, "nav_labels_measured", True)
        else "PLACEHOLDER labels: an icon-only rail was measured, but its "
             "icons were not identified and no text was readable"
    )
    # The bar may have been recognised from its labels rather than from a
    # coloured strip, in which case only the semantics know about it.
    nav_sections = list(getattr(sem, "nav_sections", []) or []) if sem else []
    has_nav = bool(getattr(sem, "has_bottom_nav", False)) or spec.has_bottom_nav
    if has_nav:
        if not nav_labels:
            items = max(3, min(spec.bottom_nav_items, 5))
            nav_labels = ["Home", "Search", "Activity", "Saved", "Profile"][:items]
            nav_source = "PLACEHOLDER labels: no text was recognised"
        nav_labels = nav_labels[:6]
        nav_items = "\n".join(
            "          AdaptiveNavigationDestination(\n"
            "            icon: Icon(Icons.%s),\n"
            "            selectedIcon: Icon(Icons.%s),\n"
            "            label: %s,%s\n"
            "          )," % (
                _nav_icons(l)[0], _nav_icons(l)[1], _dart_str(l),
                ("\n            section: %s," % _dart_str(nav_sections[i]))
                if i < len(nav_sections) and nav_sections[i] else "",
            )
            for i, l in enumerate(nav_labels)
        )
        # AdaptiveScaffold, not Scaffold with a NavigationBar: it switches
        # between a bottom bar, a navigation rail and a permanent side drawer
        # as the window widens, which a fixed bottom bar cannot do. The same
        # destination list drives all three, so nothing here is phone-specific.
        nav = f"""
      // Destinations: {nav_source}.
      // Icons are guessed from each label's wording, not from the image.
      // AdaptiveScaffold renders these as a bottom bar on a phone, a rail on
      // a tablet and a permanent side drawer on a desktop window.
      destinations: const <AdaptiveNavigationDestination>[
{nav_items}
      ],
      selectedIndex: _navIndex,
      onSelectedIndexChange: (i) => setState(() => _navIndex = i),"""

    # --------------------------------------------------------- field block
    field_block = ""
    if fields:
        lines = [
            "  // Placeholder data read from the reference image, kept here so it is",
            "  // obvious what still needs binding. Replace each with your real",
            "  // source; do not ship these values.",
        ]
        for name, val, origin in fields:
            lines.append("  // TODO: bind — %s" % origin)
            lines.append("  final String %s = %s;" % (name, _dart_str(val)))
        field_block = "\n".join(lines) + "\n"

    nav_state = "  int _navIndex = 0;\n\n" if nav else ""
    if nav:
        # AdaptiveScaffold applies SafeArea itself.
        scaffold_open = "AdaptiveScaffold({nav}".format(nav=nav)
    else:
        scaffold_open = "Scaffold("

    # Plain comments, not doc comments: this block sits above the import
    # directives, where a `///` comment is a dangling library doc and trips
    # the analyzer.
    sidebar_note = (
        "// A sidebar %dpx wide was detected; AdaptiveScaffold renders one\n"
        "// automatically at the expanded and large breakpoints.\n"
        % spec.sidebar_width
        if spec.has_sidebar
        else ""
    )

    # Relative luminance of the measured page decides which design the
    # reference was drawn in. 0.5 is the midpoint of the sRGB ramp.
    body_padding = int(knobs.get("padding", max(12, spec.gutter)))
    radius_large = max(int(knobs.get("radius", spec.radius)), 0)
    radius_medium = max(radius_large - 4, 2)

    _bg = spec.background.lstrip("#")
    _lum = sum(
        int(_bg[i:i + 2], 16) * w for i, w in ((0, 0.299), (2, 0.587), (4, 0.114))
    ) / 255.0
    brightness_name = "light" if _lum >= 0.5 else "dark"

    kinds: dict = {}
    for el in elements:
        kinds[el.kind] = kinds.get(el.kind, 0) + 1
    kind_summary = ", ".join(f"{v} {k}" for k, v in sorted(kinds.items())) or "none"

    if ocr_on:
        text_note = (
            "// Text was READ from the image by %s:\n"
            "//   headings, metric labels and navigation names are reproduced as\n"
            "//   static chrome. Metric VALUES are application data, so they are\n"
            "//   emitted as placeholder fields marked `TODO: bind` rather than\n"
            "//   written into the widget tree.\n"
            "//   Region roles: %s" % (getattr(sem, "ocr_engine", "?"), kind_summary)
        )
    else:
        text_note = (
            "// NO TEXT WAS READ. %s\n"
            "//   Every label below is a placeholder, not something measured.\n"
            "//   Run `python3 tool/_ocr.py --check` to see why."
            % (getattr(sem, "ocr_reason", "No OCR backend available.") or "")
        )

    sem_notes = ""
    for n in (getattr(sem, "notes", []) or []) if sem else []:
        sem_notes += "//   - %s\n" % n

    return f'''// GENERATED SCAFFOLD — review before use.
//
// Produced by tool/screenshot_to_flutter.py from:
//   {spec.source}  ({spec.width}x{spec.height}, {spec.orientation})
//
// What was MEASURED from the image:
//   background {spec.background}   surface {spec.surface}   accent {spec.accent}
//   corner radius ~{spec.radius}px   surfaces {"outlined" if spec.outlined_surfaces else "shadowed"}
//   {n_cards} card-like region(s), about {cols} per row
//   bottom navigation: {"yes, %d destination(s)" % len(nav_labels) if has_nav else "none detected"}
//
{text_note}
//
// What is still NOT known, and is marked TODO below:
//   every binding to live data, the real icons, and the content of any region
//   that could not be classified. This file is a styled shell, not a
//   replacement for your screen. Move your existing widgets into it; never
//   paste values read off the screenshot over live data.
{sem_notes}{sidebar_note}
import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// The brightness the reference screenshot was designed in, from the measured
/// page luminance. The measured palette is applied only at this brightness;
/// the other one falls back to the preset's own colours.
const Brightness {class_name.lower()}Brightness = Brightness.{brightness_name};

/// Theme matching the reference screenshot.
///
/// The preset was chosen by scoring the measured radius and surface treatment
/// against each built-in preset; the seed is the accent colour sampled from
/// the image.
///
/// [fontFamily] is left null by default, which means the platform font. Pass
/// your brand family to apply it everywhere, including button labels. Widget
/// tests that capture this screen should pass a family they have registered,
/// since a null family has no font to fall back to under the test renderer.
ThemeData {class_name.lower()}Theme(
  Brightness brightness, {{
  String? fontFamily,
}}) {{
  final base = MagicThemeFactory.createTheme(
    preset: MagicPreset.{preset},
    brightness: brightness,
    fontFamily: fontFamily,
    seedColor: const {_dart_color(spec.accent)},
    tokens: (t) => t.copyWith(
      radiusLarge: {radius_large},
      radiusMedium: {radius_medium},
      outlined: {str(spec.outlined_surfaces).lower()},
    ),
  );
  if (brightness != {class_name.lower()}Brightness) return base;

  // Page and card colours measured from the reference. A preset supplies a
  // harmonious default pair, but the reference's own pair is the thing being
  // matched, and on this image the two differ by only a few steps -- exactly
  // the kind of distinction a generated palette loses.
  const page = {_dart_color(spec.background)};
  const card = {_dart_color(spec.surface)};
  return base.copyWith(
    scaffoldBackgroundColor: page,
    colorScheme: base.colorScheme.copyWith(
      surface: page,
      surfaceContainerLowest: card,
    ),
    cardTheme: base.cardTheme.copyWith(color: card),
  );
}}

class {class_name} extends StatefulWidget {{
  const {class_name}({{super.key}});

  @override
  State<{class_name}> createState() => _{class_name}State();
}}

class _{class_name}State extends State<{class_name}> {{
{nav_state}{field_block}
  @override
  Widget build(BuildContext context) {{
    // MagicAdaptiveApp sits below the Theme and resolves fluid typography
    // against the real viewport, so headings grow on a desktop window while
    // body copy holds its reading size. Without it this screen would paint
    // phone-sized type on a 1920px display.
    return MagicAdaptiveApp(
      child: {scaffold_open}
        body: SingleChildScrollView(
          padding: EdgeInsets.all({body_padding}),
          child: AdaptiveContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
{header}
{body_cards}
              ],
            ),
          ),
        ),
      ),
    );
  }}
}}
'''


# ===========================================================================
# IR emitter
#
# Walks the hierarchical layout IR and emits a responsive Flutter widget tree.
# The flat-grid generator it replaces produced the same shape for every
# screenshot; this one follows the structure the XY-cut actually found.
#
# Mapping, and why:
#   column  -> Column            a vertical stack, separated by MagicGapBox
#   row     -> SmartFlex         NOT Row: a row of panels that is right on a
#                                desktop is wrong on a phone, and SmartFlex
#                                becomes a Column when the width runs out
#   grid    -> SmartGrid         with balanceRows, so four tiles are 2x2 or
#                                4x1 rather than 3+1
#   card    -> MagicStatCard / MagicPanel, by variant
#   text    -> FluidText         resolved below MagicAdaptiveApp
#   section -> heading row
# ===========================================================================


class _Emitter:
    """Emits Dart for an IR tree, collecting live-data fields as it goes."""

    def __init__(self, spec, min_item, knobs=None):
        self.spec = spec
        self.min_item = min_item
        self.knobs = knobs or {}
        self.used = set()
        self.fields = []
        self.unsupported = 0

    # ------------------------------------------------------------- helpers
    def _field(self, label, value, origin):
        name = _ident(label or "value", self.used, origin)
        self.fields.append((name, value, f"{label} {origin.lower()}".strip()))
        return name

    # --------------------------------------------------------------- cards
    def _stat(self, node):
        p = node.props
        label = p.get("label", "")
        args = ["label: %s," % _dart_str(label)]
        if p.get("value"):
            args.append("value: %s," % self._field(label, p["value"], "Value"))
        else:
            args.append("value: '',")
        args.append("icon: Icons.%s," % _icon_for(label))
        if p.get("tone"):
            # Measured from the card's own icon chip, not chosen from the
            # label's wording.
            args.append("tone: %s," % _tone_const(p["tone"]))
        if p.get("delta"):
            args.append("delta: %s," % self._field(label, p["delta"], "Delta"))
            args.append("deltaTone: %s," % _tone_const(p.get("delta_tone", "")))
        if p.get("caption"):
            args.append("caption: %s," % _dart_str(p["caption"]))
        return "MagicStatCard(\n" + _indent("\n".join(args), 2) + "\n)"

    def _panel(self, node):
        p = node.props
        title = p.get("title") or p.get("label") or ""
        items = p.get("items") or []
        if not title and not items:
            # An "Untitled" card is worse than an honest note: it looks like
            # finished UI and has to be hunted down and deleted.
            self.unsupported += 1
            return "// UNSUPPORTED region %dx%d at (%d,%d): no title or rows " \
                   "were recognised" % (node.w, node.h, node.x, node.y)
        clipped = set(p.get("clipped") or [])
        if items:
            rows = "\n".join(
                ("    // NOTE: this line looks clipped in the reference; the\n"
                 "    //       missing characters are not invented here.\n"
                 if t in clipped else "")
                + "    ListTile(\n"
                "      contentPadding: EdgeInsets.zero,\n"
                "      title: Text(%s),\n"
                "    )," % _dart_str(t)
                for t in items[:8]
            )
            child = (
                "Column(\n"
                "  crossAxisAlignment: CrossAxisAlignment.stretch,\n"
                "  children: <Widget>[\n%s\n  ],\n"
                ")" % _indent(rows, 2)
            )
            body = "  // TODO: replace these rows with your real collection.\n"
        else:
            child = "const SizedBox.shrink()"
            body = "  // TODO: move the existing subtree for this panel here.\n"
        # MagicPanel's title is optional. Inventing "Untitled" for a panel
        # whose heading was never recognised puts a word on screen that is not
        # in the reference, which is exactly what this generator must not do.
        title_arg = "  title: %s,\n" % _dart_str(title) if title else ""
        badge = p.get("badge")
        trailing = (
            "  trailing: MagicBadge(%s),\n" % _dart_str(badge) if badge else ""
        )
        return "MagicPanel(\n%s%s%s  child: %s,\n)" % (
            title_arg, trailing, body, child,
        )

    # ------------------------------------------------------------ children
    def _children(self, node, gap: int):
        out = []
        for i, c in enumerate(node.children):
            dart = self.emit(c)
            if not dart:
                continue
            if out and gap:
                out.append("const MagicGapBox(height: %d)," % gap)
            out.append(dart + ",")
        return "\n".join(out)

    # ---------------------------------------------------------------- walk
    def emit(self, node) -> str:
        kind = node.kind

        if kind == "text":
            role = node.props.get("role", "bodyMedium")
            return "FluidText(\n  %s,\n  role: FluidTextRole.%s,\n)" % (
                _dart_str(node.props.get("text", "")), role,
            )

        if kind == "card":
            variant = node.props.get("variant")
            if variant == "stat" and node.props.get("label"):
                return self._stat(node)
            return self._panel(node)

        if kind in ("image", "icon"):
            # A sized, labelled placeholder. Nothing here claims to know what
            # the block was: no icon is named and no asset is referenced.
            p = node.props
            self.unsupported += 1
            return (
                "// %s block measured %dx%d at (%d,%d); its content was NOT\n"
                "// identified. Replace this placeholder with the real widget.\n"
                "MagicEmptyState(\n"
                "  icon: Icons.%s,\n"
                "  title: 'Unidentified %s region',\n"
                "  message: 'Measured %dx%d in the reference. Nothing was "
                "invented for it.',\n"
                ")" % (
                    p.get("measured", kind), p.get("width", node.w),
                    p.get("height", node.h), node.x, node.y,
                    "image_outlined" if kind == "image" else "widgets_outlined",
                    p.get("measured", kind),
                    p.get("width", node.w), p.get("height", node.h),
                )
            )

        if kind == "unsupported":
            # Reported, not papered over with a placeholder card.
            self.unsupported += 1
            reason = node.props.get("reason", "not classified")
            return "// UNSUPPORTED region %dx%d at (%d,%d): %s" % (
                node.w, node.h, node.x, node.y, reason.replace("\n", " "),
            )

        if kind == "grid":
            items = "\n".join(
                _indent(self.emit(c), 2) + "," for c in node.children
            )
            return (
                "SmartGrid(\n"
                "  minItemWidth: %d,\n"
                "  spacing: %d,\n"
                "  runSpacing: %d,\n"
                "  balanceRows: true,\n"
                "  sizing: SmartGridSizing.intrinsic,\n"
                "  shrinkWrap: true,\n"
                "  physics: const NeverScrollableScrollPhysics(),\n"
                "  children: <Widget>[\n%s\n  ],\n"
                ")" % (
                    self.min_item,
                    self.knobs.get("grid_spacing", 16),
                    self.knobs.get("grid_spacing", 16),
                    _indent(items, 2),
                )
            )

        if kind == "row":
            # SmartFlex, not Row: these panels sat side by side in a desktop
            # screenshot, and must stack on a phone instead of being squeezed.
            items = "\n".join(
                "    SmartFlexItem(\n      child: %s,\n    )," %
                _indent(self.emit(c), 6).lstrip()
                for c in node.children
            )
            return (
                "SmartFlex(\n"
                "  collapseBreakpoint: %d,\n"
                "  gap: %d,\n"
                "  crossAxisAlignment: CrossAxisAlignment.start,\n"
                "  children: <Widget>[\n%s\n  ],\n"
                ")" % (
                    self.knobs.get("collapse_breakpoint", 720),
                    self.knobs.get("row_gap", 16),
                    items,
                )
            )

        if kind == "column":
            inner = self._children(node, gap=self.knobs.get("column_gap", 16))
            if not inner:
                return ""
            return (
                "Column(\n"
                "  crossAxisAlignment: CrossAxisAlignment.stretch,\n"
                "  children: <Widget>[\n%s\n  ],\n"
                ")" % _indent(inner, 4)
            )

        if kind == "section":
            title = node.props.get("title", "")
            action = node.props.get("action", "")
            trailing = (
                "\n    TextButton(\n"
                "      // TODO: wire this action.\n"
                "      onPressed: () {},\n"
                "      child: Text(%s),\n"
                "    )," % _dart_str(action)
                if action else ""
            )
            return (
                "Row(\n"
                "  children: <Widget>[\n"
                "    Expanded(\n"
                "      child: FluidText(\n"
                "        %s,\n"
                "        role: FluidTextRole.titleMedium,\n"
                "      ),\n"
                "    ),%s\n"
                "  ],\n"
                ")" % (_dart_str(title), trailing)
            )

        return ""
