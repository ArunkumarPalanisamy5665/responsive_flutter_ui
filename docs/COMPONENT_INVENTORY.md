# Component Inventory

For the full 72-widget `MG*` alias mapping and pending rename proposals, see [API.md](API.md).
For accessibility status per interactive component and chart, see [ACCESSIBILITY.md](ACCESSIBILITY.md).

## Core & Sizing

- `MagicAdaptiveApp` (`MGAdaptive`)
- `BreakpointConfig`, `DeviceType` (`compact < 600`, `medium < 1024`, `expanded < 1440`, `large >= 1440`)
- `package:magic_adaptive_ui/mg.dart`: `.w`, `.h`, `.f`, `.r`, `.g`, `.i`, `.p`, `.pt`, `.pb`, `.pl`, `.pr`, `.px`, `.py`, `.ps`, `.pe`, `.wp`, `.hp`, `.vw`, `.vh`

## Layout & Navigation

- `AdaptiveContainer` (`MGContainer`)
- `AdaptiveScaffold` (`MGScaffold`)
- `AdaptiveMasterDetail` (`MGMasterDetail`)
- `MagicListView` (`MGListView`), `MagicGridView` (`MGGridView`)
- `SmartFlex`, `ResponsiveGrid`, `AdaptiveSliverGrid`

## Components

- `AdaptiveButton` (`MGButton`), `MagicIconButton` (`MGIconButton`)
- `AdaptiveCard` (`MGCard`), `AdaptiveText` (`MGText`)
- `MagicTextField` (`MGTextField`), `MagicOtpField` (`MGOtpField`), `MagicSearchBar` (`MGSearchBar`)
- `MagicDropdown`, `MagicSwitchTile`, `MagicCheckbox`, `MagicRadio`
- `MagicDatePicker`, `MagicTimePicker`, `MagicSlider`
- `MagicDialog`, `MagicBottomSheet`, `MagicToast`
- `MagicStateView` (`MGStateView`), `MagicEmptyState` (`MGEmptyState`)
- `MagicCarousel`, `MagicDataTable`, `MagicPagination`, `MagicTreeView`, `MagicAvatar`, `MagicProductCard`, `MagicStatCard`, `MagicDeviceTile`
- Charts: `MagicDonutChart`, `MagicBarChart`, `MagicLineChart`, `MagicTrendChart` (`MGTrendChart`)

## Experimental Optional Imports

- `package:magic_adaptive_ui/json_ui.dart`
- `package:magic_adaptive_ui/ai.dart`
- `package:magic_adaptive_ui/mcp.dart`
