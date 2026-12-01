PROJECT
magic_adaptive_ui is a Flutter package for responsive layouts, theming and reusable widgets.
Goal: any Flutter developer can add it from GitHub and use it in a new or existing app.
It will NOT be published to pub.dev. Do not add any pub.dev publishing work.

PRODUCT REQUIREMENTS
- ONE package and one install. Optional features use separate imports.
- Keep and improve what exists. No full rewrite. Replace a part only with evidence
  that fixing it is impractical, and only after my approval.
- Keep these features: responsive sizing, adaptive layouts and navigation,
  components, theme presets with light and dark, debug HUD, testing helpers,
  and JSON UI, AI and MCP (experimental until verified).
- Two styles, same sizing rules: MG widgets (MGContainer) or standard Flutter
  widgets (Container) with 12.w, 24.h, 24.f, 24.pt.
- Short public names with the MG prefix: MGContainer, MGCard, MGListView, MGGridView.
- Automatic responsive defaults with one-line setup; developers can override them.
- Every component looks modern and consistent and is customizable.
- Default template screens that developers copy and edit.

STRICT RULES
1. Read the relevant source and tests before editing. Never guess an API.
2. Do only the current task. List other problems you find under "Found, not fixed".
3. Bug fix order: write a test, run it, show it FAILS, fix the code, show it PASSES.
   If you cannot reproduce a bug, stop and report that. Do not change code to "fix" it.
4. Never delete, skip or weaken a test, add an ignore comment, or relax lint rules to get a pass.
   If a requested behaviour change makes an old test wrong, update it and explain why.
5. No new dependencies without my approval.
6. Support the Flutter version declared in pubspec.yaml (>=3.27.0). Do not use newer APIs.
7. No dependency on any state management library.
8. Colors, text styles and spacing come from the Theme or design tokens, or can be overridden.
9. New or changed user-visible text must be overridable by the developer.
10. New or changed UI must work with: 320dp to 1920dp width, text scale 2.0,
    light and dark themes, and left-to-right and right-to-left.
11. Interactive widgets must support screen readers, keyboard and visible focus,
    with touch targets of at least 48x48dp on touch devices.
12. Every public API you change needs a doc comment. Record breaking changes in
    MIGRATION.md with before and after code, and update CHANGELOG.md.
13. Do not commit, push or delete files outside the task. Ask before removing a public API
    unless the task explicitly says to remove it.
14. If a requirement is unclear or conflicts with the code, stop and ask.

REQUIRED CHECKS (root, and every package you touched)
  dart format --output=none --set-exit-if-changed .
  flutter analyze
  flutter test

FINAL REPORT (always)
- Files changed, with the reason for each
- Failing-then-passing evidence for each bug
- Exact commands run and their real results
- Breaking changes
- Not verified (anything you could not run or check)
- Found, not fixed
Never say "done" or "passing" for something you did not run.
