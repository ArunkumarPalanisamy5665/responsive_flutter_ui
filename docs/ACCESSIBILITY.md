# Accessibility & Localization Audit

Audit date: 2026-12-01  
Scope: Interactive widgets and charts in `lib/`

> **Manual / Device Checks (`Not tested`):**
> TalkBack (Android), VoiceOver (iOS/macOS), hardware keyboard traversal on real devices, and human visual inspection of every state have **not** been performed and remain `Not tested` until a person performs them.

## 1. Interactive Widgets & Charts Matrix

Legend: `Pass` (verified by automated widget tests), `Fail` (known gap found in code/tests), `Not tested` (not yet verified by automated test or manual assistive-tech check).

| Widget (`MG*` / Full) | Semantics | Keyboard | Focus Ring | Touch Target (`>=48dp`) | Contrast | Text Scale `2.0` | RTL | Reduced Motion |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `MGOtpField` (`MagicOtpField`) | Pass | Pass | Pass | Pass | Pass (`>=3:1`) | Pass | Pass | Not tested |
| `MGButton` (`AdaptiveButton`) | Pass | Pass | Pass | Pass (`48dp` compact) | Pass (presets) | Pass | Pass | Pass |
| `MGIconButton` (`MagicIconButton`) | Pass | Pass | Pass | Pass (`48x48dp` padded) | Pass (presets) | Pass | Pass | Pass |
| `MGCard` (`AdaptiveCard`, w/ `onTap`) | Not tested | Not tested | Not tested | Not tested | Pass (presets) | Pass | Pass | Pass |
| `MGTextField` (`MagicTextField`) | Not tested | Not tested | Not tested | Not tested | Not tested | Pass | Not tested | Not tested |
| `MGSearchBar` (`MagicSearchBar`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested |
| `MGDropdown` (`MagicDropdown`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested |
| `MGCheckboxGroup` (`MagicCheckboxGroup`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested |
| `MGRadioGroup` (`MagicRadioGroup`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested |
| `MGSwitchTile` (`MagicSwitchTile`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | **Fail** (`Alignment.centerLeft/Right`) | Not tested |
| `MGSlider` (`MagicSlider`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested |
| `MGDatePicker` (`MagicDatePickerField`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested |
| `MGTimePicker` (`MagicTimePickerField`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested |
| `MGCalendar` (`MagicCalendar`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested |
| `MGScaffold` (`AdaptiveScaffold`) | Not tested | Not tested | Not tested | Not tested | Pass (presets) | Pass | **Fail** (`SafeArea(right: false)`) | Not tested |
| `MGMasterDetail` (`AdaptiveMasterDetail`) | Not tested | Not tested | Not tested | Not tested | Not tested | Pass | Not tested | Not tested |
| `MGDialog` (`AdaptiveDialog`) | Not tested | Not tested | Not tested | Not tested | Not tested | Pass | Not tested | Not tested |
| `MGPopup` (`MagicBottomSheet` / `MagicToast`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested |
| `MGCarousel` (`MagicCarousel`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | **Fail** (`left: 8`/`right: 8` arrows) | Not tested |
| `MGAccordion` (`MagicAccordion`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested |
| `MGTabs` (`MagicTabs`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | **Fail** (`Alignment.centerLeft/Right` gradient) | Not tested |
| `MGSegmented` (`MagicSegmentedControl`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested |
| `MGChip` (`MagicChip`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested |
| `MGStepper` (`MagicStepper`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested |
| `MGPagination` (`MagicPagination`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested |
| `MGBreadcrumbs` (`MagicBreadcrumbs`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested |
| `MGTreeView` (`MagicTreeView`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | **Fail** (`EdgeInsets.only(left: ...)`) | Not tested |
| `MGContextMenu` (`MagicContextMenu`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested |
| `MagicPopover` | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | **Fail** (`Alignment.topLeft`) | Not tested |
| `MagicCommandBar` | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested |
| `MGDataTable` (`MagicDataTable`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested |
| `MGThemeSwitcher` (`MagicThemeSwitcher`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested |
| `MGTrendChart` (`MagicTrendChart`) | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested |
| `MagicDonutChart` | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | **Fail** (`EdgeInsets.only(right: 6)`) | Not tested |
| `MagicEnergyMeter` | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested |
| `MagicEnergyFlow` | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested | Not tested |

## 2. Hardcoded English UI Strings Found

| File | Hardcoded String(s) | Status |
| :--- | :--- | :--- |
| `lib/src/layouts/adaptive_scaffold.dart` | `'More'`, `'More destinations'`, `'Expand sidebar'`, `'Collapse sidebar'` | Pending localization/override |
| `lib/src/components/magic_pagination.dart` | `'Previous page'`, `'Next page'` | Pending localization/override |
| `lib/src/components/magic_search_bar.dart` | `'Filter'` | Pending localization/override |
| `lib/src/components/magic_bottom_sheet.dart` | `'Close'` | Pending localization/override |
| `lib/src/components/magic_text_field.dart` | `'Show'`, `'Hide'`, `'Clear'` | Pending localization/override |
