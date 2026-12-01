"""Tests for the screenshot -> Flutter pipeline.

Run: python3 tool/test_pipeline.py

Stdlib unittest only, to match the rest of the tooling: these must run on a
machine with no pip packages installed. Tests that need a text recogniser skip
themselves when none is available rather than failing, so the suite is still
meaningful on a Linux box without Apple Vision or tesseract.
"""

from __future__ import annotations

import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import _ir
import _metrics
import _ocr
import _snapshot
import _regions
import _semantics
from _analyze import _interior_fill as _analyze_interior_fill  # noqa: E402
from _analyze import snap_regions_to_surface  # noqa: E402
from _analyze import (DesignSpec, Region, analyze, detect_media_regions,
                      icon_rail_count, region_tone, remeasure_surface)
import refine as _refine
from _generate import generate, pick_preset
from _img import load

HERE = os.path.dirname(os.path.abspath(__file__))
SHOT = os.path.join(
    HERE, "..", "example", "test", "screenshots", "12_mobile_premium_saas_light.png"
)


def line(text, x, y, w, h, conf=1.0):
    return _ocr.TextLine(text=text, x=x, y=y, w=w, h=h, confidence=conf, raw=text)


def spec_with(cards, **kw):
    s = DesignSpec(
        source="synthetic.png",
        width=kw.pop("width", 390),
        height=kw.pop("height", 844),
        orientation="portrait",
        background="#F7F8FA",
        surface="#FFFFFF",
        accent="#465D91",
        on_background="#101214",
    )
    s.cards = cards
    for k, v in kw.items():
        setattr(s, k, v)
    return s


class TextHygiene(unittest.TestCase):
    def test_strips_symbol_icon_prefix(self):
        self.assertEqual(_ocr.clean_text("# Filters"), "Filters")
        self.assertEqual(_ocr.clean_text("⬤ Settings"), "Settings")

    def test_strips_single_letter_icon_prefix(self):
        self.assertEqual(_ocr.clean_text("L Export"), "Export")

    def test_keeps_legitimate_text(self):
        for s in ("Total revenue", "$48,260", "+12.4%", "6m 12s", "A/B tests"):
            self.assertEqual(_ocr.clean_text(s), s)

    def test_noise_detection(self):
        self.assertTrue(_ocr.is_noise(""))
        self.assertTrue(_ocr.is_noise("::"))
        self.assertFalse(_ocr.is_noise("29"))
        self.assertFalse(_ocr.is_noise("OK"))


class Classification(unittest.TestCase):
    def classify(self, reg, lines):
        return _semantics._classify_region(reg, lines)

    def test_stat_card(self):
        reg = Region(x=0, y=0, w=356, h=122, fill="#FFFFFF", radius=16)
        el = self.classify(reg, [
            line("+12.4%", 300, 25, 42, 12),
            line("$48,260", 16, 60, 78, 27),
            line("Total revenue", 16, 95, 74, 11),
        ])
        self.assertEqual(el.kind, "stat")
        self.assertEqual(el.value, "$48,260")
        self.assertEqual(el.label, "Total revenue")
        self.assertEqual(el.delta, "+12.4%")
        self.assertEqual(el.delta_tone, "success")

    def test_negative_delta_is_danger(self):
        reg = Region(x=0, y=0, w=356, h=122, fill="#FFFFFF", radius=16)
        el = self.classify(reg, [
            line("-0.3%", 300, 25, 33, 10),
            line("4.7%", 16, 60, 48, 25),
            line("Conversion", 16, 95, 60, 12),
        ])
        self.assertEqual(el.delta_tone, "danger")

    def test_icon_glyph_read_as_digits_is_not_the_value(self):
        # Vision transcribes a small icon as "29"; the real value is taller.
        reg = Region(x=0, y=0, w=356, h=122, fill="#FFFFFF", radius=16)
        el = self.classify(reg, [
            line("29", 24, 20, 18, 13),
            line("3,842", 16, 60, 55, 25),
            line("Active users", 16, 95, 65, 11),
        ])
        self.assertEqual(el.kind, "stat")
        self.assertEqual(el.value, "3,842")
        self.assertEqual(el.label, "Active users")
        self.assertNotIn("29", (el.value, el.label, el.caption))

    def test_uniform_rows_are_a_list(self):
        reg = Region(x=0, y=0, w=356, h=240, fill="#FFFFFF", radius=16)
        el = self.classify(reg, [
            line("Alpha", 16, 10, 60, 12),
            line("Bravo", 16, 40, 60, 12),
            line("Charlie", 16, 70, 60, 12),
            line("Delta", 16, 100, 60, 12),
        ])
        self.assertEqual(el.kind, "list")
        self.assertEqual(el.items, ["Alpha", "Bravo", "Charlie", "Delta"])

    def test_heading_at_top_edge_is_a_panel(self):
        reg = Region(x=0, y=0, w=356, h=200, fill="#FFFFFF", radius=16)
        el = self.classify(reg, [
            line("Recent activity", 16, 6, 104, 17),
            line("some body copy that is clearly not a metric", 16, 60, 200, 11),
        ])
        self.assertEqual(el.kind, "panel")
        self.assertEqual(el.title, "Recent activity")

    def test_empty_region_is_unknown_and_says_so(self):
        reg = Region(x=0, y=0, w=100, h=100, fill="#FFFFFF", radius=8)
        el = self.classify(reg, [])
        self.assertEqual(el.kind, "unknown")
        self.assertEqual(el.confidence, "none")
        self.assertIn("no text", el.why)


class NavigationAndChrome(unittest.TestCase):
    def build(self):
        # Two cards, so the fill-based path is exercised: with fewer than two
        # the analyser falls back to text-derived regions, which is a separate
        # code path covered by BorderlessRegions below.
        cards = [
            Region(x=17, y=163, w=356, h=122, fill="#FFFFFF", radius=16),
            Region(x=17, y=300, w=356, h=122, fill="#FFFFFF", radius=16),
        ]
        spec = spec_with(cards, has_bottom_nav=True, bottom_nav_items=4)
        ocr = _ocr.OcrResult("stub", True, lines=[
            line("Overview", 16, 28, 93, 20),
            line("Performance across your workspace", 16, 60, 345, 15),
            line("$48,260", 31, 200, 78, 27),
            line("Total revenue", 31, 240, 74, 11),
            # The second card needs its own text: a box with nothing in it is
            # an icon tile or a button, not a content card, and the analyser
            # now says so. See ContentCardFilter.
            line("3,842", 31, 337, 62, 25),
            line("Active users", 31, 377, 70, 11),
            line("Recent activity", 32, 748, 104, 17),
            line("View all", 303, 753, 48, 12),
            line("Overview", 13, 818, 50, 12),
            line("Catalog", 94, 817, 43, 14),
            line("Reports", 173, 817, 44, 12),
            line("Inbox", 255, 817, 33, 13),
            line("Design", 331, 818, 38, 11),
        ])
        return _semantics.derive(spec, ocr)

    def test_uses_the_fill_path(self):
        self.assertEqual(self.build().region_source, "fill")

    def test_reads_title_and_subtitle(self):
        sem = self.build()
        self.assertEqual(sem.title, "Overview")
        self.assertTrue(sem.subtitle.startswith("Performance across"))

    def test_nav_row_excludes_the_section_heading_above_it(self):
        sem = self.build()
        self.assertEqual(
            sem.nav_labels, ["Overview", "Catalog", "Reports", "Inbox", "Design"]
        )
        self.assertNotIn("Recent activity", sem.nav_labels)
        self.assertNotIn("View all", sem.nav_labels)

    def test_section_heading_keeps_its_action(self):
        sem = self.build()
        self.assertEqual(len(sem.sections), 1)
        self.assertEqual(sem.sections[0]["title"], "Recent activity")
        self.assertEqual(sem.sections[0]["action"], "View all")

    def test_label_count_disagreeing_with_geometry_is_reported(self):
        sem = self.build()
        self.assertTrue(any("geometry counted 4" in n for n in sem.notes))


class LiveDataSeparation(unittest.TestCase):
    """The rule that matters: chrome is reproduced, data is not."""

    def setUp(self):
        cards = [Region(x=0, y=100, w=356, h=122, fill="#FFFFFF", radius=16)]
        spec = spec_with(cards)
        ocr = _ocr.OcrResult("stub", True, lines=[
            line("$48,260", 16, 150, 78, 27),
            line("Total revenue", 16, 190, 74, 11),
            line("+12.4%", 300, 120, 42, 12),
        ])
        self.sem = _semantics.derive(spec, ocr)
        self.dart = generate(spec, "HomeScreen", self.sem)

    def test_label_is_emitted_as_static_chrome(self):
        self.assertIn("label: 'Total revenue'", self.dart)

    def test_value_is_not_inlined_into_the_widget_tree(self):
        self.assertNotIn("value: '\\$48,260'", self.dart)
        self.assertIn("value: totalRevenueValue", self.dart)

    def test_value_is_a_field_marked_for_binding(self):
        self.assertIn("// TODO: bind — Total revenue", self.dart)
        self.assertIn("final String totalRevenueValue = '\\$48,260';", self.dart)

    def test_delta_is_also_treated_as_data(self):
        self.assertIn("delta: totalRevenueDelta", self.dart)
        self.assertIn("deltaTone: MagicTone.success", self.dart)


class GeneratorSafety(unittest.TestCase):
    def test_quotes_and_interpolation_in_labels_are_escaped(self):
        cards = [Region(x=0, y=100, w=356, h=122, fill="#FFFFFF", radius=16)]
        spec = spec_with(cards)
        ocr = _ocr.OcrResult("stub", True, lines=[
            line("12", 16, 150, 78, 27),
            line("Bob's $total {x}", 16, 190, 74, 11),
        ])
        dart = generate(spec, "S", _semantics.derive(spec, ocr))
        self.assertIn("Bob\\'s \\$total {x}", dart)

    def test_identifiers_are_unique_and_valid(self):
        cards = [
            Region(x=0, y=100, w=200, h=100, fill="#FFFFFF", radius=8),
            Region(x=0, y=220, w=200, h=100, fill="#FFFFFF", radius=8),
        ]
        spec = spec_with(cards)
        ocr = _ocr.OcrResult("stub", True, lines=[
            line("10", 16, 120, 50, 24), line("Total", 16, 160, 40, 11),
            line("20", 16, 240, 50, 24), line("Total", 16, 280, 40, 11),
        ])
        dart = generate(spec, "S", _semantics.derive(spec, ocr))
        self.assertIn("final String totalValue =", dart)
        self.assertIn("final String totalValue2 =", dart)

    def test_no_ocr_degrades_to_placeholders_and_says_so(self):
        cards = [Region(x=0, y=100, w=356, h=122, fill="#FFFFFF", radius=16)]
        spec = spec_with(cards, has_bottom_nav=True, bottom_nav_items=3)
        ocr = _ocr.OcrResult("none", False, reason="no backend on this machine")
        sem = _semantics.derive(spec, ocr)
        dart = generate(spec, "S", sem)
        self.assertIn("NO TEXT WAS READ", dart)
        self.assertIn("no backend on this machine", dart)
        # With no text there is nothing to name, so the region is reported as
        # unsupported rather than dressed up as a titled card.
        self.assertIn("UNSUPPORTED region", dart)
        self.assertTrue(any("placeholder" in n for n in sem.notes))

    def test_generated_source_is_balanced(self):
        cards = [Region(x=0, y=100, w=356, h=122, fill="#FFFFFF", radius=16)]
        spec = spec_with(cards, has_bottom_nav=True, bottom_nav_items=3)
        ocr = _ocr.OcrResult("stub", True, lines=[
            line("7", 16, 150, 40, 24), line("Open tickets", 16, 190, 70, 11),
        ])
        dart = generate(spec, "TicketScreen", _semantics.derive(spec, ocr))
        for a, b in (("(", ")"), ("{", "}"), ("[", "]")):
            self.assertEqual(dart.count(a), dart.count(b), f"unbalanced {a}{b}")


class XYCut(unittest.TestCase):
    """Region discovery from text layout, for pages with no card fill."""

    def test_splits_between_tiles_but_not_inside_one(self):
        # 4px between a value and its label; 88px to the next tile. The cut
        # threshold has to land between the two.
        lines = [
            line("$48,260", 16, 100, 78, 27), line("Total revenue", 16, 131, 74, 11),
            line("3,842", 16, 230, 55, 25), line("Active users", 16, 261, 65, 11),
        ]
        regs = _regions.discover(lines, 390, 844)
        self.assertEqual(len(regs), 2)
        self.assertEqual([l.text for l in regs[0].lines], ["$48,260", "Total revenue"])
        self.assertEqual([l.text for l in regs[1].lines], ["3,842", "Active users"])

    def test_keeps_a_delta_with_its_own_tile_not_the_next_one(self):
        # The gap inside a tile (value -> delta) is WIDER than the gap across
        # the tile boundary (delta -> next value). Cutting at the widest gap
        # therefore pairs each delta with the wrong tile; anchoring on the
        # dominant line is what gets this right.
        lines = [
            line("$48,260", 300, 200, 122, 40), line("+12.4%", 471, 160, 84, 28),
            line("3,842", 584, 200, 110, 40), line("+5.1%", 760, 160, 76, 28),
        ]
        regs = _regions.discover(lines, 1440, 900)
        self.assertEqual(len(regs), 2)
        first = {l.text for l in regs[0].lines}
        self.assertEqual(first, {"$48,260", "+12.4%"})

    def test_too_little_text_yields_nothing(self):
        self.assertEqual(_regions.discover([line("Solo", 0, 0, 40, 12)], 390, 844), [])


class BorderlessRegions(unittest.TestCase):
    """A page whose cards share the page colour: no fill to detect."""

    def build(self):
        # One bogus region is what the colour detector produces on such a
        # page: it chases the most common non-background colour, which is text.
        spec = spec_with([Region(x=0, y=0, w=380, h=800, fill="#B3C5FF", radius=0)])
        ocr = _ocr.OcrResult("stub", True, lines=[
            line("Overview", 16, 28, 93, 20),
            line("Performance across your whole workspace", 16, 60, 345, 15),
            line("+12.4%", 300, 180, 42, 12),
            line("$48,260", 24, 220, 78, 27),
            line("Total revenue", 24, 252, 74, 11),
            line("+5.1%", 300, 330, 42, 12),
            line("3,842", 24, 370, 55, 25),
            line("Active users", 24, 402, 65, 11),
            line("Overview", 13, 818, 50, 12),
            line("Catalog", 94, 817, 43, 14),
            line("Reports", 173, 817, 44, 12),
            line("Inbox", 255, 817, 33, 13),
            line("Design", 331, 818, 38, 11),
        ])
        return spec, _semantics.derive(spec, ocr)

    def test_falls_back_to_text_derived_regions(self):
        _, sem = self.build()
        self.assertEqual(sem.region_source, "text")
        self.assertGreaterEqual(len(sem.elements), 2)

    def test_recovers_the_metric_tiles(self):
        _, sem = self.build()
        stats = {(e.label, e.value, e.delta) for e in sem.elements if e.kind == "stat"}
        self.assertIn(("Total revenue", "$48,260", "+12.4%"), stats)
        self.assertIn(("Active users", "3,842", "+5.1%"), stats)

    def test_promotes_a_colourless_navigation_row(self):
        _, sem = self.build()
        self.assertEqual(
            sem.nav_labels, ["Overview", "Catalog", "Reports", "Inbox", "Design"]
        )

    def test_says_the_bounds_were_inferred_not_measured(self):
        _, sem = self.build()
        self.assertTrue(any("text layout" in n for n in sem.notes))

    def test_header_is_not_emitted_as_a_card(self):
        _, sem = self.build()
        self.assertEqual(sem.title, "Overview")
        self.assertFalse([e for e in sem.elements if e.title == "Overview"])

    def test_a_label_above_its_value_is_not_a_metric(self):
        # An icon transcribed as digits, sitting below a section link.
        reg = Region(x=0, y=700, w=360, h=120, fill="#FFFFFF", radius=8)
        el = _semantics._classify_region(reg, [
            line("View all", 247, 747, 48, 12),
            line("88", 96, 785, 33, 20),
        ])
        self.assertNotEqual(el.kind, "stat")


# Recorded `tesseract <img> stdout --psm 11 tsv` output. Keeping a fixture
# means the Windows and Linux normalisation path is exercised on any host,
# including one with no tesseract installed.
TESSERACT_TSV = (
    "level\tpage_num\tblock_num\tpar_num\tline_num\tword_num\tleft\ttop\t"
    "width\theight\tconf\ttext\n"
    "5\t1\t1\t1\t1\t1\t16\t28\t93\t20\t96.21\tOverview\n"
    "5\t1\t2\t1\t1\t1\t31\t230\t78\t27\t94.00\t$48,260\n"
    "5\t1\t3\t1\t1\t1\t31\t259\t40\t11\t91.50\tTotal\n"
    "5\t1\t3\t1\t1\t2\t75\t259\t34\t11\t90.10\trevenue\n"
    "5\t1\t4\t1\t1\t1\t10\t300\t10\t10\t12.00\tnoise\n"
    "5\t1\t5\t1\t1\t1\t20\t400\t10\t10\t-1\t\n"
    "4\t1\t6\t1\t0\t0\t0\t0\t0\t0\t-1\n"
)


@unittest.skipUnless(os.path.isfile(SHOT), "reference screenshot not present")
class MediaRegions(unittest.TestCase):
    """Non-text blocks are measured and reported, never identified."""

    @classmethod
    def setUpClass(cls):
        cls.img = load(SHOT)
        cls.spec = analyze(cls.img, SHOT)
        cls.ocr = _ocr.recognize(SHOT)
        if not cls.ocr.available:
            raise unittest.SkipTest("no OCR backend")

    def test_an_icon_chip_is_found_inside_a_metric_tile(self):
        card = self.spec.cards[0]
        inside = self.ocr.within(card.x, card.y, card.w, card.h, -2)
        found = detect_media_regions(
            self.img, card, self.spec.background, self.spec.surface, inside
        )
        self.assertTrue(found)
        self.assertEqual(found[0]["kind"], "icon")
        # The reference's chips are 34x34; allow for sampling granularity.
        self.assertAlmostEqual(found[0]["w"], 34, delta=8)
        self.assertAlmostEqual(found[0]["h"], 34, delta=8)

    def test_text_pixels_are_not_reported_as_media(self):
        card = self.spec.cards[0]
        inside = self.ocr.within(card.x, card.y, card.w, card.h, -2)
        found = detect_media_regions(
            self.img, card, self.spec.background, self.spec.surface, inside
        )
        for m in found:
            for line_obj in inside:
                overlap_x = min(m["x"] + m["w"], line_obj.right) - max(
                    m["x"], line_obj.x)
                overlap_y = min(m["y"] + m["h"], line_obj.bottom) - max(
                    m["y"], line_obj.y)
                self.assertFalse(
                    overlap_x > m["w"] * 0.6 and overlap_y > m["h"] * 0.6,
                    f"{m} covers the text {line_obj.text!r}",
                )

    def test_a_tiny_region_yields_nothing(self):
        tiny = Region(x=0, y=0, w=6, h=6, fill="#FFFFFF", radius=0)
        self.assertEqual(
            detect_media_regions(self.img, tiny, self.spec.background,
                                 self.spec.surface, []),
            [],
        )

    def test_nothing_is_identified(self):
        card = self.spec.cards[0]
        found = detect_media_regions(
            self.img, card, self.spec.background, self.spec.surface, []
        )
        for m in found:
            self.assertEqual(
                set(m), {"kind", "x", "y", "w", "h", "shades"},
                "a media region must carry measurements only",
            )
            self.assertIn(m["kind"], {"icon", "image", "chart"})

    def test_a_measured_block_becomes_a_sized_placeholder(self):
        el = _semantics.Element(kind="unknown", x=10, y=20, w=80, h=80,
                                radius=0)
        el.media = [{"kind": "image", "x": 12, "y": 22, "w": 64, "h": 64,
                     "shades": 20}]
        node = _ir._card_from_element(el)
        self.assertEqual(node.kind, "image")
        self.assertFalse(node.props["identified"])
        self.assertEqual(node.props["width"], 64)

    def test_the_placeholder_never_names_an_asset_or_icon(self):
        spec = spec_with([Region(x=0, y=100, w=200, h=200, fill="#FFF",
                                 radius=8)])
        sem = _semantics.Semantics(ocr_engine="stub", ocr_available=True)
        node = _ir.IRNode("image", 10, 20, 80, 80,
                          props={"measured": "image", "width": 64,
                                 "height": 64, "identified": False})
        sem.ir = _ir.IRNode("screen", 0, 0, 390, 844, children=[node])
        dart = generate(spec, "S", sem)
        self.assertIn("was NOT", dart)
        self.assertIn("MagicEmptyState", dart)
        self.assertNotIn("AssetImage", dart)
        self.assertNotIn("Image.asset", dart)
        self.assertNotIn("NetworkImage", dart)


class CrossPlatformOcr(unittest.TestCase):
    """The non-macOS backend, verified without needing a non-macOS host."""

    def lines(self, tsv=None):
        return _ocr.parse_tesseract_tsv(TESSERACT_TSV if tsv is None else tsv)

    def test_words_are_joined_into_lines(self):
        texts = [l.text for l in self.lines()]
        self.assertIn("Total revenue", texts)

    def test_boxes_span_every_word_in_the_line(self):
        line_obj = next(l for l in self.lines() if l.text == "Total revenue")
        self.assertEqual(line_obj.x, 31)
        self.assertEqual(line_obj.y, 259)
        self.assertEqual(line_obj.w, 109 - 31)   # 75 + 34 - 31
        self.assertEqual(line_obj.h, 11)

    def test_low_confidence_rows_are_dropped(self):
        self.assertNotIn("noise", [l.text for l in self.lines()])

    def test_blank_and_layout_rows_are_ignored(self):
        self.assertTrue(all(l.text for l in self.lines()))

    def test_output_matches_the_vision_schema(self):
        for l in self.lines():
            for attr in ("text", "x", "y", "w", "h", "confidence", "words",
                         "raw", "cx", "cy", "right", "bottom"):
                self.assertTrue(hasattr(l, attr), f"missing {attr}")
            self.assertIsInstance(l.words[0], _ocr.Word)
            self.assertLessEqual(l.confidence, 1.0)

    def test_lines_come_back_in_reading_order(self):
        ys = [l.y for l in self.lines()]
        self.assertEqual(ys, sorted(ys))

    def test_windows_line_endings_parse(self):
        self.assertEqual(
            [l.text for l in self.lines(TESSERACT_TSV.replace("\n", "\r\n"))],
            [l.text for l in self.lines()],
        )

    def test_malformed_rows_do_not_raise(self):
        junk = TESSERACT_TSV + "garbage\trow\n5\t1\t1\n\n"
        self.assertTrue(self.lines(junk))

    def test_icon_artefacts_are_cleaned_on_this_backend_too(self):
        tsv = (TESSERACT_TSV.splitlines()[0] + "\n"
               + "5\t1\t9\t1\t1\t1\t40\t108\t10\t14\t90.0\t#\n"
               + "5\t1\t9\t1\t1\t2\t56\t108\t47\t14\t90.0\tFilters\n")
        self.assertEqual([l.text for l in self.lines(tsv)], ["Filters"])

    def test_install_hint_is_specific_to_the_host(self):
        hint = _ocr.tesseract_install_hint()
        self.assertIn("tesseract", hint.lower())
        self.assertGreater(len(hint), 40, "a hint must be actionable")

    def test_availability_report_separates_host_from_targets(self):
        report = _ocr.describe_availability()
        self.assertIn("host:", report)
        self.assertIn("apple-vision", report)
        self.assertIn("tesseract", report)


class PathHandling(unittest.TestCase):
    """Paths with spaces and non-ASCII characters must survive."""

    def test_a_path_with_spaces_and_unicode_is_recognised(self):
        import shutil as _sh
        import tempfile
        tmp = tempfile.mkdtemp()
        odd = os.path.join(tmp, "a folder with spaces", "réf érence ünï.png")
        os.makedirs(os.path.dirname(odd), exist_ok=True)
        _sh.copyfile(SHOT, odd)
        res = _ocr.recognize(odd)
        if not res.available:
            self.skipTest(f"no OCR backend: {res.reason}")
        self.assertTrue(res.lines)
        self.assertIn("Overview", [l.text for l in res.lines])

    def test_a_missing_file_is_reported_not_raised(self):
        res = _ocr.recognize("/no/such/file name.png")
        self.assertFalse(res.available)
        self.assertIn("no such image", res.reason)

    def test_disabling_ocr_is_explicit(self):
        res = _ocr.recognize(SHOT, backend="none")
        self.assertFalse(res.available)
        self.assertIn("disabled", res.reason)


class CountBadges(unittest.TestCase):
    """A count beside a heading is a badge, not the heading."""

    def classify(self, lines):
        reg = Region(x=0, y=0, w=300, h=200, fill="#FFFFFF", radius=8)
        return _semantics._classify_region(reg, lines)

    def test_a_trailing_count_does_not_become_the_title(self):
        # Both sit on the top row; the badge happens to be a pixel higher.
        el = self.classify([
            line("2 waiting", 210, 9, 70, 13),
            line("Queue", 16, 10, 60, 20),
            line("Northwind import", 16, 60, 120, 12),
            line("Weekly digest", 16, 90, 110, 12),
        ])
        self.assertEqual(el.kind, "panel")
        self.assertEqual(el.title, "Queue")
        self.assertEqual(el.badge, "2 waiting")
        self.assertNotIn("2 waiting", el.items)

    def test_a_bare_digit_run_is_also_a_badge(self):
        el = self.classify([
            line("Alerts", 16, 10, 60, 20),
            line("12", 260, 11, 20, 13),
            line("Disk nearly full", 16, 60, 120, 12),
            line("Sync delayed", 16, 90, 110, 12),
        ])
        self.assertEqual(el.title, "Alerts")
        self.assertEqual(el.badge, "12")

    def test_a_heading_with_no_badge_is_untouched(self):
        el = self.classify([
            line("Recent activity", 16, 10, 120, 20),
            line("Report exported", 16, 60, 120, 12),
            line("Invite accepted", 16, 90, 110, 12),
        ])
        self.assertEqual(el.title, "Recent activity")
        self.assertEqual(el.badge, "")


class ClippedText(unittest.TestCase):
    """Text the reference cut off is flagged, never completed."""

    def test_a_line_shifted_right_of_the_margin_is_flagged(self):
        # Intact rows share x=358; the clipped one starts at 370 because its
        # leading glyph was cut away.
        rows = [
            line("Report exported", 358, 400, 110, 19),
            line("two seats added", 358, 440, 110, 17),
            line("billing sync enabled", 360, 480, 120, 17),
            line("orkspace create", 370, 360, 107, 23),
        ]
        out = _semantics._clipped_texts(rows)
        self.assertEqual(out, ["orkspace create"])

    def test_ordinary_lowercase_rows_are_not_flagged(self):
        rows = [
            line("Report exported", 358, 400, 110, 19),
            line("two seats added", 358, 440, 110, 17),
            line("billing sync enabled", 360, 480, 120, 17),
        ]
        self.assertEqual(_semantics._clipped_texts(rows), [])

    def test_a_distant_column_is_not_mistaken_for_clipping(self):
        rows = [
            line("Report exported", 358, 400, 110, 19),
            line("Invite accepted", 358, 440, 110, 17),
            line("Something else", 360, 480, 110, 17),
            line("view all", 946, 400, 50, 13),
        ]
        self.assertEqual(_semantics._clipped_texts(rows), [])

    def test_the_flag_reaches_the_generated_code_as_a_note(self):
        el = _semantics.Element(kind="panel", x=0, y=0, w=10, h=10, radius=0)
        el.title = "Recent activity"
        el.items = ["orkspace create", "Report exported"]
        el.clipped = ["orkspace create"]
        node = _ir._card_from_element(el)
        self.assertEqual(node.props["clipped"], ["orkspace create"])


class SnapshotInterop(unittest.TestCase):
    """Refinement writes must land in the history the Dart CLI already reads."""

    def setUp(self):
        import tempfile
        self.root = tempfile.mkdtemp()
        os.makedirs(os.path.join(self.root, "lib"), exist_ok=True)
        self.rel = "lib/screen.dart"
        with open(os.path.join(self.root, self.rel), "w") as fh:
            fh.write("class Original {}\n")

    def test_commit_writes_the_manifest_schema_dart_expects(self):
        txn = _snapshot.commit(
            self.root, {self.rel: "class Refined {}\n"}, screens=["Refined"],
            reference="/tmp/ref.png", validation={"ssim_after": 0.6},
        )
        import json
        with open(os.path.join(self.root, ".magic_adaptive",
                               "manifest.json")) as fh:
            manifest = json.load(fh)
        self.assertEqual(len(manifest), 1)
        entry = manifest[0]
        for key in ("id", "timestamp", "screens", "reference", "files",
                    "validation"):
            self.assertIn(key, entry)
        for key in ("path", "hashBefore", "hashAfter", "snapshot"):
            self.assertIn(key, entry["files"][0])
        self.assertTrue(txn["id"].startswith("txn_"))

    def test_the_original_is_snapshotted_verbatim(self):
        _snapshot.commit(self.root, {self.rel: "class Refined {}\n"},
                         screens=["Refined"])
        snaps = []
        for base, _, names in os.walk(
            os.path.join(self.root, ".magic_adaptive", "snapshots")
        ):
            snaps += [os.path.join(base, n) for n in names]
        self.assertEqual(len(snaps), 1)
        with open(snaps[0]) as fh:
            self.assertEqual(fh.read(), "class Original {}\n")

    def test_the_target_is_actually_written(self):
        _snapshot.commit(self.root, {self.rel: "class Refined {}\n"},
                         screens=["Refined"])
        with open(os.path.join(self.root, self.rel)) as fh:
            self.assertEqual(fh.read(), "class Refined {}\n")

    def test_a_second_commit_appends_rather_than_replaces(self):
        _snapshot.commit(self.root, {self.rel: "a\n"}, screens=["S"])
        _snapshot.commit(self.root, {self.rel: "b\n"}, screens=["S"])
        import json
        with open(os.path.join(self.root, ".magic_adaptive",
                               "manifest.json")) as fh:
            self.assertEqual(len(json.load(fh)), 2)

    def test_preview_renders_a_diff_without_writing(self):
        diff = _snapshot.unified_diff("a\n", "b\n", self.rel)
        self.assertIn("-a", diff)
        self.assertIn("+b", diff)


class ResponsiveGate(unittest.TestCase):
    """A candidate must not fix one viewport by breaking another."""

    def test_extra_viewports_are_declared(self):
        self.assertGreaterEqual(len(_refine.RESPONSIVE_VIEWPORTS), 3)
        widths = [w for (w, _) in _refine.RESPONSIVE_VIEWPORTS]
        self.assertLess(min(widths), 400, "a narrow viewport must be checked")
        self.assertGreater(max(widths), 1200, "a wide viewport must be checked")

    def test_text_drift_without_a_structural_gain_is_rejected(self):
        base = _metrics.Metrics(ssim=0.60, text_placement=0.020,
                                text_coverage=0.9, region_iou=0.8)
        drifted = _metrics.Metrics(ssim=0.605, text_placement=0.030,
                                   text_coverage=0.9, region_iou=0.8)
        self.assertIn("moves text", _refine.gates(base, drifted))

    def test_text_drift_is_allowed_when_structure_improves_markedly(self):
        base = _metrics.Metrics(ssim=0.60, text_placement=0.020,
                                text_coverage=0.9, region_iou=0.8)
        better = _metrics.Metrics(ssim=0.66, text_placement=0.030,
                                  text_coverage=0.9, region_iou=0.9)
        self.assertEqual(_refine.gates(base, better), "")


class VisualMetrics(unittest.TestCase):
    """Each metric is reported on its own; none may mask another."""

    def test_identical_images_score_perfectly(self):
        img = load(SHOT)
        self.assertGreater(_metrics.ssim(img, img), 0.99)

    def test_ssim_falls_for_a_different_image(self):
        a = load(SHOT)
        b = load(os.path.join(HERE, "..", "example", "test", "screenshots",
                              "02_mobile_modern_dark.png"))
        self.assertLess(_metrics.ssim(a, b), _metrics.ssim(a, a))

    def test_region_similarity_is_scale_independent(self):
        # The same layout at two sizes is the same layout.
        small = [Region(x=10, y=10, w=100, h=50, fill="#FFF", radius=8)]
        big = [Region(x=20, y=20, w=200, h=100, fill="#FFF", radius=8)]
        iou, delta = _metrics.region_similarity(small, big, 200, 200, 400, 400)
        self.assertGreater(iou, 0.95)
        self.assertEqual(delta, 0)

    def test_region_similarity_reports_a_count_difference(self):
        one = [Region(x=0, y=0, w=10, h=10, fill="#FFF", radius=0)]
        three = one * 3
        _, delta = _metrics.region_similarity(one, three, 100, 100, 100, 100)
        self.assertEqual(delta, 2)

    def test_text_metrics_reward_matching_placement(self):
        ref = [line("Total revenue", 20, 100, 80, 12)]
        same = [line("Total revenue", 20, 100, 80, 12)]
        moved = [line("Total revenue", 20, 700, 80, 12)]
        cov_a, place_a, _ = _metrics.text_metrics(ref, same, 390, 844, 390, 844)
        cov_b, place_b, _ = _metrics.text_metrics(ref, moved, 390, 844, 390, 844)
        self.assertEqual(cov_a, 1.0)
        self.assertEqual(cov_b, 1.0)
        self.assertLess(place_a, place_b)

    def test_missing_text_lowers_coverage(self):
        ref = [line("A", 0, 0, 10, 10), line("B", 0, 40, 10, 10)]
        cov, _, _ = _metrics.text_metrics(ref, [line("A", 0, 0, 10, 10)],
                                          100, 100, 100, 100)
        self.assertAlmostEqual(cov, 0.5)

    def test_cost_is_dominated_by_layout_not_colour(self):
        base = _metrics.Metrics(ssim=0.6, region_iou=0.8, text_coverage=1.0,
                                text_placement=0.02, type_size_delta=0.1)
        worse_colour = _metrics.Metrics(**{**base.to_dict(), "bg_delta": 400.0})
        worse_layout = _metrics.Metrics(**{**base.to_dict(),
                                           "text_placement": 0.25})
        self.assertLess(worse_colour.cost(), worse_layout.cost(),
                        "a colour shift must not outrank a layout regression")

    def test_overflow_is_never_free(self):
        clean = _metrics.Metrics(ssim=0.6)
        over = _metrics.Metrics(ssim=0.6, overflow=1)
        self.assertGreater(over.cost(), clean.cost())


class RefinementGates(unittest.TestCase):
    """A candidate must earn its way in."""

    def base(self, **kw):
        d = dict(ssim=0.6, region_iou=0.8, text_coverage=0.9,
                 text_placement=0.02, overflow=0, region_count_delta=0)
        d.update(kw)
        return _metrics.Metrics(**d)

    def test_a_build_failure_is_rejected(self):
        bad = self.base()
        bad.analysis_ok = False
        self.assertIn("build", _refine.gates(self.base(), bad))

    def test_new_overflow_is_rejected(self):
        self.assertIn("overflow",
                      _refine.gates(self.base(), self.base(overflow=1)))

    def test_losing_text_is_rejected(self):
        why = _refine.gates(self.base(), self.base(text_coverage=0.5))
        self.assertIn("loses text", why)

    def test_component_drift_is_rejected(self):
        why = _refine.gates(self.base(), self.base(region_count_delta=5))
        self.assertIn("component count", why)

    def test_a_clean_candidate_passes(self):
        self.assertEqual(_refine.gates(self.base(), self.base(ssim=0.7)), "")

    def test_equal_text_coverage_is_not_a_loss(self):
        # Float equality must not reject an otherwise identical candidate.
        self.assertEqual(
            _refine.gates(self.base(), self.base(text_coverage=0.9)), ""
        )


class RefinementKnobs(unittest.TestCase):
    """Knobs change presentation only, and do so deterministically."""

    @classmethod
    def setUpClass(cls):
        if not os.path.isfile(SHOT):
            raise unittest.SkipTest("screenshot missing")
        ocr = _ocr.recognize(SHOT)
        if not ocr.available:
            raise unittest.SkipTest("no OCR backend")
        cls.img = load(SHOT)
        cls.spec = analyze(cls.img, SHOT)
        cls.sem = _semantics.derive(cls.spec, ocr, img=cls.img)

    def gen(self, knobs=None):
        return generate(self.spec, "RefineSubject", self.sem, knobs)

    def test_generation_is_deterministic(self):
        self.assertEqual(self.gen(), self.gen())
        k = {"radius": 20, "padding": 16}
        self.assertEqual(self.gen(k), self.gen(k))

    def test_each_knob_reaches_the_output(self):
        import re
        tuned = self.gen({
            "radius": 26, "padding": 28, "min_item": 212,
            "grid_spacing": 22, "column_gap": 9, "section_gap": 38,
            "collapse_breakpoint": 611,
        })
        # column_gap and collapse_breakpoint only apply to IR column and row
        # nodes, which this reference's layout does not contain; they are
        # covered separately below rather than asserted against a screen that
        # cannot exercise them.
        for pattern in (r"radiusLarge: 26", r"EdgeInsets\.all\(28\)",
                        r"minItemWidth: 212", r"spacing: 22",
                        r"MagicGapBox\(height: 38\)"):
            self.assertRegex(tuned, pattern)

    def test_column_and_row_knobs_apply_where_those_nodes_exist(self):
        import copy
        sem = copy.copy(self.sem)
        cards = [n for n in self.sem.ir.walk() if n.kind == "card"][:2]
        sem.ir = _ir.IRNode("screen", 0, 0, 390, 844, children=[
            _ir.IRNode("column", children=[
                _ir.IRNode("row", children=list(cards)),
                _ir.IRNode("row", children=list(cards)),
            ]),
        ])
        out = generate(self.spec, "S", sem,
                       {"column_gap": 9, "collapse_breakpoint": 611})
        self.assertRegex(out, r"MagicGapBox\(height: 9\)")
        self.assertRegex(out, r"collapseBreakpoint: 611")

    def test_knobs_never_touch_data_or_logic(self):
        base, tuned = self.gen(), self.gen({"radius": 26, "padding": 28})
        for marker in ("TODO: bind", "label: 'Total revenue'",
                       "value: totalRevenueValue", "AdaptiveScaffold("):
            self.assertIn(marker, base)
            self.assertIn(marker, tuned)

    def test_the_candidate_space_is_bounded_and_ordered(self):
        self.assertEqual(
            set(_refine.KNOB_ORDER), set(_refine.KNOB_SPACE),
            "every knob must have a declared, ordered candidate list",
        )
        total = sum(len(v) for v in _refine.KNOB_SPACE.values())
        self.assertLess(total, 60, "candidate space must stay bounded")


class LayoutIR(unittest.TestCase):
    """The typed hierarchy, independent of any screenshot."""

    def tree(self):
        return _ir.IRNode("screen", 0, 0, 390, 844, children=[
            _ir.IRNode("header", children=[
                _ir.IRNode("text", props={"text": "Overview", "role": "headlineSmall"}),
            ]),
            _ir.IRNode("column", children=[
                _ir.IRNode("grid", props={"balanced": True}, children=[
                    _ir.IRNode("card", props={"variant": "stat", "label": "A"}),
                    _ir.IRNode("card", props={"variant": "stat", "label": "B"}),
                ]),
            ]),
        ])

    def test_round_trips_through_a_dict(self):
        t = self.tree()
        self.assertEqual(_ir.IRNode.from_dict(t.to_dict()).to_dict(), t.to_dict())

    def test_round_trips_through_json(self):
        import json
        t = self.tree()
        again = _ir.IRNode.from_dict(json.loads(json.dumps(t.to_dict())))
        self.assertEqual(again.outline(), t.outline())

    def test_a_valid_tree_reports_no_problems(self):
        self.assertEqual(_ir.validate(self.tree()), [])

    def test_a_leaf_may_not_have_children(self):
        bad = _ir.IRNode("text", children=[_ir.IRNode("card")])
        self.assertTrue(any("leaf" in m for m in _ir.validate(bad)))

    def test_containment_rules_are_enforced(self):
        bad = _ir.IRNode("grid", children=[_ir.IRNode("navigation")])
        self.assertTrue(any("may not contain" in m for m in _ir.validate(bad)))

    def test_depth_and_counts(self):
        t = self.tree()
        self.assertEqual(t.count("card"), 2)
        self.assertEqual(t.depth(), 4)


class NestedDetection(unittest.TestCase):
    """Parent-child reconstruction from the cut tree."""

    def classify(self, box, lines):
        return _semantics._classify_region(
            Region(x=box[0], y=box[1], w=box[2], h=box[3], fill="#FFF", radius=8),
            lines,
        )

    def build(self, lines, **kw):
        spec = spec_with([Region(x=0, y=0, w=380, h=800, fill="#B3C5FF", radius=0)], **kw)
        ocr = _ocr.OcrResult("stub", True, lines=lines)
        return _semantics.derive(spec, ocr)

    def test_a_row_of_tiles_becomes_a_balanced_grid(self):
        lines = []
        for i, (label, value) in enumerate(
            [("Total revenue", "$48,260"), ("Active users", "3,842"),
             ("Conversion", "4.7%"), ("Avg. session", "6m 12s")]
        ):
            x = 20 + i * 90
            lines.append(line(value, x, 200, 70, 27))
            lines.append(line(label, x, 232, 70, 11))
        sem = self.build(lines, width=390, height=844)
        grids = [n for n in sem.ir.walk() if n.kind == "grid"]
        self.assertEqual(len(grids), 1)
        self.assertEqual(len(grids[0].children), 4)
        self.assertTrue(grids[0].props.get("balanced"))

    def test_side_by_side_panels_become_a_row(self):
        lines = [
            line("Recent activity", 20, 400, 120, 20),
            line("Nothing yet to show here", 20, 440, 160, 12),
            line("Queue", 260, 400, 60, 20),
            line("Two items waiting", 260, 440, 120, 12),
        ]
        sem = self.build(lines, width=1440, height=900)
        rows = [n for n in sem.ir.walk() if n.kind == "row"]
        self.assertTrue(rows, sem.ir.outline())
        self.assertGreaterEqual(len(rows[0].children), 2)

    def test_the_tree_is_structurally_valid(self):
        lines = [
            line("Overview", 20, 20, 90, 24),
            line("A longer subtitle line for the page", 20, 56, 300, 13),
            line("$48,260", 20, 200, 70, 27),
            line("Total revenue", 20, 232, 70, 11),
            line("3,842", 20, 320, 60, 27),
            line("Active users", 20, 352, 70, 11),
        ]
        sem = self.build(lines)
        self.assertEqual(_ir.validate(sem.ir), [], sem.ir.outline())

    def test_runs_of_cards_group_without_swallowing_a_different_card(self):
        children = [
            _ir.IRNode("card", props={"variant": "stat", "label": f"S{i}"})
            for i in range(4)
        ] + [_ir.IRNode("card", props={"variant": "panel", "title": "Activity"})]
        col = _ir.IRNode("column", children=children)
        out = _ir._collapse(col)
        kinds = [c.kind for c in out.children]
        self.assertEqual(kinds, ["grid", "card"])
        self.assertEqual(len(out.children[0].children), 4)


@unittest.skipUnless(os.path.isfile(SHOT), "reference screenshot not present")
class MeasuredStyling(unittest.TestCase):
    """Styling that is read from the reference, not chosen for it."""

    @classmethod
    def setUpClass(cls):
        cls.img = load(SHOT)
        cls.spec = analyze(cls.img, SHOT)
        ocr = _ocr.recognize(SHOT)
        if not ocr.available:
            raise unittest.SkipTest("no OCR backend")
        cls.sem = _semantics.derive(cls.spec, ocr, img=cls.img)

    def test_each_tile_tone_is_measured_from_its_own_chip(self):
        tones = {
            e.label: e.tone for e in self.sem.elements if e.kind == "stat"
        }
        self.assertEqual(tones["Total revenue"], "success")
        self.assertEqual(tones["Active users"], "info")
        self.assertEqual(tones["Conversion"], "warning")

    def test_tones_reach_the_generated_code(self):
        dart = generate(self.spec, "HomeScreen", self.sem)
        self.assertIn("tone: MagicTone.success", dart)
        self.assertIn("tone: MagicTone.warning", dart)

    def test_a_grey_chip_yields_no_tone(self):
        # A region of flat background has nothing coloured to read.
        flat = Region(x=0, y=0, w=40, h=40, fill="#FFFFFF", radius=0)
        self.assertEqual(
            region_tone(self.img, flat, self.spec.background, self.spec.surface),
            "",
        )

    def test_the_measured_palette_is_emitted(self):
        dart = generate(self.spec, "HomeScreen", self.sem)
        self.assertIn("scaffoldBackgroundColor: page", dart)
        self.assertIn("surfaceContainerLowest: card", dart)
        self.assertIn(self.spec.background.lstrip("#").upper(), dart)

    def test_brightness_follows_the_reference(self):
        dart = generate(self.spec, "HomeScreen", self.sem)
        self.assertIn("Brightness.light", dart)


class DarkReferenceFidelity(unittest.TestCase):
    """A dark screenshot must stay dark, with its own two-tone surface."""

    SHOT = os.path.join(
        HERE, "..", "example", "test", "screenshots", "02_mobile_modern_dark.png"
    )

    @classmethod
    def setUpClass(cls):
        if not os.path.isfile(cls.SHOT):
            raise unittest.SkipTest("screenshot missing")
        ocr = _ocr.recognize(cls.SHOT)
        if not ocr.available:
            raise unittest.SkipTest("no OCR backend")
        cls.img = load(cls.SHOT)
        cls.spec = analyze(cls.img, cls.SHOT)
        cls.before_surface = cls.spec.surface
        cls.sem = _semantics.derive(cls.spec, ocr, img=cls.img)

    def test_card_fill_is_remeasured_from_inside_the_regions(self):
        # The pixel pass picks the most common non-page colour, which on this
        # image is an icon accent rather than any surface.
        self.assertEqual(self.before_surface, "#B3C5FF")
        self.assertEqual(self.spec.surface, "#0D0E13")

    def test_card_and_page_stay_distinct(self):
        self.assertNotEqual(self.spec.surface, self.spec.background)

    def test_the_dark_design_is_preserved(self):
        dart = generate(self.spec, "DarkScreen", self.sem)
        self.assertIn("Brightness.dark", dart)
        self.assertIn("0xFF121318", dart)  # measured page
        self.assertIn("0xFF0D0E13", dart)  # measured card

    def test_a_same_colour_card_is_reported_as_borderless(self):
        out = remeasure_surface(self.img, [], self.spec.background)
        self.assertIsNone(out, "no regions must not invent a surface")


@unittest.skipUnless(os.path.isfile(SHOT), "reference screenshot not present")
class Integration(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.ocr = _ocr.recognize(SHOT)
        if not cls.ocr.available:
            raise unittest.SkipTest(f"no OCR backend: {cls.ocr.reason}")
        img = load(SHOT)
        cls.spec = analyze(img, SHOT)
        cls.sem = _semantics.derive(cls.spec, cls.ocr)

    def test_reads_every_metric_label(self):
        labels = {e.label for e in self.sem.elements if e.kind == "stat"}
        self.assertEqual(
            labels,
            {"Total revenue", "Active users", "Conversion", "Avg. session"},
        )

    def test_reads_the_navigation_destinations(self):
        self.assertEqual(
            self.sem.nav_labels,
            ["Overview", "Catalog", "Reports", "Inbox", "Design"],
        )

    def test_every_region_is_classified(self):
        self.assertTrue(self.sem.elements)
        self.assertFalse([e for e in self.sem.elements if e.kind == "unknown"])

    def test_preset_still_matches(self):
        self.assertEqual(pick_preset(self.spec), "premiumSaaS")

    def test_grid_column_width_follows_the_measured_card(self):
        # The reference card measures 356px on a 390px phone. The generator
        # tracks that measurement but caps it, so a desktop window is not
        # locked to a phone's column width; a phone still gets one column
        # because the cap stays above half its width.
        dart = generate(self.spec, "HomeScreen", self.sem)
        self.assertIn("minItemWidth: 300", dart)
        self.assertGreaterEqual(self.spec.cards[0].w, 300)

    def test_generated_screen_is_responsive_and_fluid(self):
        dart = generate(self.spec, "HomeScreen", self.sem)
        # Navigation that reflows, typography that resolves below the engine.
        self.assertIn("AdaptiveScaffold(", dart)
        self.assertIn("AdaptiveNavigationDestination(", dart)
        self.assertIn("MagicAdaptiveApp(", dart)
        self.assertIn("FluidText(", dart)
        self.assertIn("role: FluidTextRole.headlineSmall", dart)
        # A pre-resolved style would be read above MagicAdaptiveApp and would
        # never see the viewport-adjusted theme.
        self.assertNotIn("textTheme.headlineSmall", dart)
        self.assertNotIn("bottomNavigationBar:", dart)

    def test_no_empty_placeholder_panels(self):
        dart = generate(self.spec, "HomeScreen", self.sem)
        self.assertNotIn("TODO: section content", dart)


class ContentCardFilter(unittest.TestCase):
    """Regression cover for the zero-IoU defect on screenshots 01, 03 and 05.

    The colour-fill detector returned icon tiles and buttons as "cards" on
    those three references. Because it returned two or more of them, the
    text-based fallback never ran, and the regions compared against the
    candidate were junk -- which is why region IoU read 0.000 even though
    both sides rendered real panels.
    """

    def card(self, x, y, w, h):
        return Region(x=x, y=y, w=w, h=h, fill="#FFFFFF", radius=12)

    def line(self, text, x, y, w=60, h=14):
        return _ocr.TextLine(text=text, x=x, y=y, w=w, h=h)

    def test_an_icon_tile_is_not_a_card(self):
        tile = self.card(125, 130, 34, 34)
        self.assertEqual(_semantics.content_cards([tile], []), [])

    def test_a_button_is_not_a_card(self):
        button = self.card(654, 26, 111, 48)
        lines = [self.line("Export", 670, 40)]
        self.assertEqual(_semantics.content_cards([button], lines), [])

    def test_a_stat_card_is_a_card(self):
        stat = self.card(17, 163, 356, 122)
        lines = [
            self.line("Total revenue", 33, 180),
            self.line("$48,260", 33, 210),
            self.line("+12.4%", 300, 180),
        ]
        self.assertEqual(len(_semantics.content_cards([stat], lines)), 1)

    def test_text_outside_the_box_does_not_count(self):
        stat = self.card(17, 163, 356, 122)
        far = [self.line("Overview", 33, 700), self.line("View all", 60, 740)]
        self.assertEqual(_semantics.content_cards([stat], far), [])

    def test_junk_detection_falls_back_to_text_regions(self):
        # Four junk boxes must not out-vote the fallback the way they did on
        # screenshots 01, 03 and 05. The text layout below is the same shape
        # BorderlessRegions uses, so the fallback has real structure to find.
        spec = spec_with([
            self.card(300, 26, 111, 48),   # a filled button
            self.card(125, 130, 34, 34),   # three icon tiles
            self.card(216, 130, 34, 34),
            self.card(306, 130, 34, 34),
        ])
        ocr = _ocr.OcrResult("stub", True, lines=[
            line("Export", 316, 40, 60, 14),
            line("Overview", 16, 228, 93, 20),
            line("+12.4%", 300, 300, 42, 12),
            line("$48,260", 24, 340, 78, 27),
            line("Total revenue", 24, 372, 74, 11),
            line("+5.1%", 300, 450, 42, 12),
            line("3,842", 24, 490, 55, 25),
            line("Active users", 24, 522, 65, 11),
            line("-0.3%", 300, 600, 42, 12),
            line("4.7%", 24, 640, 55, 25),
            line("Conversion", 24, 672, 65, 11),
        ])
        sem = _semantics.derive(spec, ocr)
        self.assertEqual(sem.region_source, "text")
        self.assertGreaterEqual(len(sem.elements), 2)


class SsimRegressionGate(unittest.TestCase):
    """A gain in one metric must not silently pay for a loss in another.

    Screenshot 10 regressed by 0.007 SSIM in the previous benchmark while
    gaining nothing measurable: the scalar cost hid it.
    """

    def base(self, **kw):
        d = dict(ssim=0.6, region_iou=0.4, text_coverage=0.9,
                 text_placement=0.02, overflow=0, region_count_delta=0)
        d.update(kw)
        return _metrics.Metrics(**d)

    def test_similarity_loss_with_no_gain_is_rejected(self):
        why = _refine.gates(self.base(), self.base(ssim=0.59))
        self.assertIn("loses similarity", why)

    def test_similarity_loss_paid_for_by_regions_is_allowed(self):
        cand = self.base(ssim=0.587, region_iou=0.70)
        self.assertEqual(_refine.gates(self.base(), cand), "")

    def test_similarity_loss_paid_for_by_placement_is_allowed(self):
        cand = self.base(ssim=0.587, text_placement=0.005)
        self.assertEqual(_refine.gates(self.base(), cand), "")

    def test_noise_sized_similarity_loss_is_tolerated(self):
        cand = self.base(ssim=0.5995)
        self.assertEqual(_refine.gates(self.base(), cand), "")

    def test_a_similarity_gain_is_still_accepted(self):
        self.assertEqual(_refine.gates(self.base(), self.base(ssim=0.7)), "")


class RegionSnapping(unittest.TestCase):
    """Growing text-derived regions out to the card they sit in.

    Regions recovered from text hug the text, so they are systematically
    smaller than the card. Measured on the holdout set, fixing this moved
    recall at IoU>=0.5 from 31% to 65%.
    """

    def canvas(self, w, h, bg):
        from _img import Image
        px = bytearray()
        for _ in range(w * h):
            px += bytes(bg)
        return Image(w, h, px)

    def fill_rect(self, img, x, y, w, h, colour):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                i = (yy * img.w + xx) * 3
                img.px[i] = colour[0]
                img.px[i + 1] = colour[1]
                img.px[i + 2] = colour[2]

    def test_a_region_grows_to_the_card_edges(self):
        img = self.canvas(200, 200, (250, 248, 254))
        self.fill_rect(img, 20, 20, 160, 100, (255, 255, 255))
        # The text occupies only a corner of the card.
        tight = Region(x=30, y=30, w=40, h=20, fill="#FFFFFF", radius=8)
        snapped = snap_regions_to_surface(img, [tight], "#FAF8FE")[0]
        self.assertEqual((snapped.x, snapped.y), (20, 20))
        self.assertEqual((snapped.w, snapped.h), (160, 100))

    def test_the_second_card_in_a_stack_also_snaps(self):
        # The probe used to sample a few pixels above the region, which in
        # a stack is the gap between two cards. Every card after the first
        # then read the page colour and refused to snap.
        img = self.canvas(200, 300, (250, 248, 254))
        self.fill_rect(img, 20, 20, 160, 80, (255, 255, 255))
        self.fill_rect(img, 20, 120, 160, 80, (255, 255, 255))
        second = Region(x=30, y=130, w=40, h=20, fill="#FFFFFF", radius=8)
        snapped = snap_regions_to_surface(img, [second], "#FAF8FE")[0]
        self.assertEqual((snapped.y, snapped.h), (120, 80))

    def test_near_white_on_near_white_is_still_two_colours(self):
        # White quantised to a bucket centre became 252, close enough to a
        # #FAF8FE page to look like the background, and snapping switched
        # itself off. The fill must come back as a real pixel.
        img = self.canvas(120, 120, (250, 248, 254))
        self.fill_rect(img, 10, 10, 100, 60, (255, 255, 255))
        region = Region(x=20, y=20, w=30, h=15, fill="#FFFFFF", radius=4)
        fill = _analyze_interior_fill(img, region)
        self.assertEqual(fill, (255, 255, 255))

    def test_a_region_on_the_bare_page_is_left_alone(self):
        img = self.canvas(120, 120, (250, 248, 254))
        region = Region(x=20, y=20, w=30, h=15, fill="#FAF8FE", radius=0)
        snapped = snap_regions_to_surface(img, [region], "#FAF8FE")[0]
        self.assertEqual(
            (snapped.x, snapped.y, snapped.w, snapped.h), (20, 20, 30, 15)
        )

    def test_an_edge_that_never_appears_cancels_the_snap(self):
        # No card, just an unbounded field of the fill colour. Growing to
        # the image border would invent a region the size of the screen.
        img = self.canvas(120, 120, (255, 255, 255))
        region = Region(x=20, y=20, w=30, h=15, fill="#FFFFFF", radius=0)
        snapped = snap_regions_to_surface(img, [region], "#FAF8FE")[0]
        self.assertEqual((snapped.w, snapped.h), (30, 15))


if __name__ == "__main__":
    unittest.main(verbosity=2)
