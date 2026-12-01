# Migration Guide

## Unreleased

### `BreakpointConfig` exclusive upper bounds

`BreakpointConfig` defaults changed from inclusive `599.0 / 1023.0 / 1439.0` (`<=`) to exclusive upper bounds `600.0 / 1024.0 / 1440.0` (`<`) so fractional widths like `599.5`, `1023.5`, and `1439.5` stay in `compact`, `medium`, and `expanded` respectively.

**Before:**
```dart
const BreakpointConfig(
  compactMax: 599.0, // compact when width <= 599.0
  mediumMax: 1023.0, // medium when width <= 1023.0
  expandedMax: 1439.0, // expanded when width <= 1439.0
);
```

**After:**
```dart
const BreakpointConfig(
  compactMax: 600.0, // compact when width < 600.0
  mediumMax: 1024.0, // medium when 600.0 <= width < 1024.0
  expandedMax: 1440.0, // expanded when 1024.0 <= width < 1440.0
);
```

If you passed custom values such as `compactMax: 480`, note that `width == 480.0` now resolves to `medium` (previously `compact`). Add `+ 1` (e.g., `481.0`) if you relied on inclusive integer equality.

### `mg.dart` `.w` and `.h` always scale pixels

In `package:magic_adaptive_ui/mg.dart`, values in `(0, 1]` on `.w` and `.h` previously acted as viewport fractions (`1.w` = full width, `0.30.w` = 30% of viewport width). `.w` and `.h` now **always** scale logical pixels (`1.w` is 1 scaled pixel). Use `.vw` / `.vh` (fractions) or `.wp` / `.hp` (percentages) for screen-share sizing.

**Before:**
```dart
import 'package:magic_adaptive_ui/mg.dart';

Container(width: 0.30.w, height: 1.h);
```

**After:**
```dart
import 'package:magic_adaptive_ui/mg.dart';

Container(width: 0.30.vw, height: 1.0.vh); // or 30.wp / 100.hp
```
