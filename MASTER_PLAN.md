# Magic Adaptive UI — Master Upgrade Plan

**Vision:** *Write Less. Design Better. Adapt Everywhere.*  
**Package:** `magic_adaptive_ui` (single installable GitHub package, `publish_to: none`)

## Phases
1. **Repository Audit & Tracking** — Full codebase audit, `docs/BASELINE.md`, `docs/UPGRADE_PROGRESS.md`.
2. **Intelligent Responsive Engine** — Viewport & parent constraints, exclusive breakpoints (`<600`, `<1024`, `<1440`), fluid scaling, structural responsiveness, overflow prevention, state preservation.
3. **Context-Free Sizing API** — `120.w`, `60.h`, `24.f`, `12.r`, `16.p`, `24.pt`, `24.pb`, `16.pl`, `16.pr`, `16.px`, `16.py`, `16.ps`, `16.pe`, `12.g`, `24.i`, `50.wp`, `50.hp`, `0.5.vw`, `0.5.vh`; `+` combining; `1.w` = 1 scaled px; live resize/rotation without losing `State`.
4. **Both Development Styles** — `MG*` widgets (`MGContainer`, `MGText`, `MGButton`, `MGCard`), standard Flutter widgets with `.w`/`.h`/`.f`/`.p`, and mixed usage without double scaling.
5. **One-Line Initialization** — `MaterialApp(builder: MagicAdaptive.builder(), ...)` + `MGConfig` / `MGTheme` overrides.
6. **Modern Premium Design System** — Unified `MagicDesignTokens` across color, typography, spacing, radius, border, shadow, elevation, motion, and control density.
7. **Theme Presets & Customization** — 7 presets (`modern`, `minimal`, `premium`, `enterprise`, `premiumSaaS`, `luxuryMinimal`, `modernFintech`) in light & dark + plain `ThemeData` fallback.
8. **Component Library & `MG*` Naming** — Full inventory in `docs/API.md` & `docs/COMPONENT_INVENTORY.md`; consistent `MG*` aliases.
9. **Component Customization** — Default, variant/size, and full property override levels.
10. **Core Visual Quality & OTP Reliability** — `MGContainer`, `MGText`, `MGButton`, `MGTextField`, `MGCard`, `MGOtpField` (single-input, 6-box style, resend/help actions, title/subtitle).
11. **Intelligent Layouts, Lists, Grids & Navigation** — `MGListView`, `MGGridView.builder`, `MGAdaptiveLayout`, `MGScaffold`, `MagicDataTable(lazyMobile: true)`.
12. **Ready-Made & Editable Templates** — Initial 6 source templates (`login`, `otp`, `dashboard`, `list_detail`, `profile`, `settings`) in `templates/` + `dart run magic_adaptive_ui:template add <name>`.
13. **Interactive Component Playground** — `example/` catalog with live previews, theme/RTL/text-scale/viewport controls.
14. **Performance & Reliability** — Selective rebuilds, controller/focus/animation/timer lifecycle, `docs/PERFORMANCE.md`.
15. **Accessibility & Localization** — `docs/ACCESSIBILITY.md`, overridable English strings, directional RTL widgets, semantics & contrast tests.
16. **Responsive Inspector & Migration Tools** — `MagicDebugOverlay`, `lint/`, `cli/`.
17. **Optional AI, MCP & JSON UI** — Isolated under `ai.dart`, `mcp.dart`, `genui.dart`.
18. **Single-Package Architecture** — `docs/ARCHITECTURE.md`, `publish_to: none`, acyclic dependencies.
19. **Comprehensive Testing & Verification** — Viewport matrix, regression tests, `dart format`, `flutter analyze`, `flutter test`.
20. **Documentation & DX** — `README.md`, `CHANGELOG.md`, `MIGRATION.md`, `CONTRIBUTING.md`, `docs/*`.
21. **CI & Six-Platform Validation** — `.github/workflows/ci.yml` + available local platform checks.
22. **Independent Integration Verification & Release Report** — External path-dependency app verification + `docs/RELEASE_REPORT.md`.
