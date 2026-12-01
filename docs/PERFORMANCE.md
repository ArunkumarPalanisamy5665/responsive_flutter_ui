# Performance Benchmarks & Optimization Guide

All numbers below were measured in **debug test mode** (`flutter test`) on macOS. Profile/release AOT benchmarks on physical devices were **Not tested**.

## 1. Context-Free Sizing & Selective Rebuild Scoping

Measured via `test/core/mg_sizing_perf_test.dart` and `test/core/rebuild_scoping_test.dart` across **30 resize frames** with 10 sized widgets + 10 breakpoint-aware widgets:

```text
PERF(debug-test, 30 frames): without_mg=[sizeBuilds=300, bpBuilds=0, ms=79] with_mg=[sizeBuilds=300, bpBuilds=300, ms=81]
```

- **Without `mg.dart` (`MagicAdaptiveRegistry.hasContextFreeReaders == false`):**
  - `MagicAdaptiveApp` skips marking `ComponentElement`s dirty on window metric changes (`bpBuilds=0`).
  - Only `MediaQuery`-dependent or `LayoutBuilder`-dependent widgets rebuild.
- **With `mg.dart` (`MagicAdaptiveRegistry.hasContextFreeReaders == true`):**
  - Context-free `.w`, `.h`, `.f`, `.r`, `.p` readers trigger live resize rebuilds without losing `StatefulWidget` `State` (`300` size builds + `300` bp builds in `81 ms` vs `79 ms` baseline).

## 2. Lazy Lists & Grids (`MGListView` & `MGGridView`)

Verified in `test/components/magic_list_and_grid_view_test.dart` and `test/components/magic_data_table_test.dart`:

- `MGListView.builder` and `MGGridView.builder` delegate to `ListView.separated` / `GridView.builder` (sliver-based lazy builders).
- **10,000-item test:** Only visible viewport items (plus `cacheExtent`) are built at initial frame (`builtCount < 50` out of `10000`).
- `MagicDataTable(lazyMobile: true)` with **1,000 rows** in a bounded viewport builds only visible rows lazily instead of materializing all 1,000 rows upfront.

## 3. Guidelines for App Developers

1. Prefer `MGListView.builder` / `MGGridView.builder` for collections larger than ~20 items.
2. Inside `ListView.builder` / `GridView.builder`, read `.w`/`.h`/`.f`/`.p` inside the item widget's `build()` method (not in a cached closure outside `build`) so resize updates propagate cleanly.
3. Keep `const` constructors on static subtrees; `MagicAdaptiveApp` only forces subtree rebuilds when context-free sizing extensions are actively used.
