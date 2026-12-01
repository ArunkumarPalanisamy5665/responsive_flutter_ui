# Public Widget API Inventory (`MG*` Naming)

Status: **Approved & implemented** — All `MG*` aliases are exported from `package:magic_adaptive_ui/magic_adaptive_ui.dart` and `package:magic_adaptive_ui/mg.dart` (`MGUiView` from `genui.dart`). Original `Adaptive*` / `Magic*` / `Smart*` names remain preserved for backward compatibility.

> **Naming convention:** Always write `MG`, never `Mg`.
>
> **Special notes requested:**
> - `MGListView`: **Not found** in `lib/` (no responsive `ListView` wrapper exists yet; proposed new widget if desired).
> - `MGGridView`: `MGGrid` already exists (`typedef MGGrid = SmartGrid;`). `MGGridView` is proposed as an alias (or `@Deprecated('Use MGGridView instead')` on `MGGrid` if approved).

## Public Widgets (72 in `lib/`)

| Current Widget | Existing `MG*` Alias | Proposed `MG*` Name | Source File |
| :--- | :--- | :--- | :--- |
| `AdaptiveButton` | `MGButton` | `MGButton` | `lib/src/components/adaptive_button.dart` |
| `AdaptiveCard` | `MGCard` | `MGCard` | `lib/src/components/adaptive_card.dart` |
| `AdaptiveContainer` | `MGContainer` | `MGContainer` | `lib/src/layouts/adaptive_container.dart` |
| `AdaptiveDialog` | `MGDialog` | `MGDialog` | `lib/src/layouts/adaptive_dialog.dart` |
| `AdaptiveImage` | `MGImage` | `MGImage` | `lib/src/components/adaptive_image.dart` |
| `AdaptiveMasterDetail` | `MGMasterDetail` | `MGMasterDetail` | `lib/src/layouts/adaptive_master_detail.dart` |
| `AdaptiveScaffold` | `MGScaffold` | `MGScaffold` | `lib/src/layouts/adaptive_scaffold.dart` |
| `AdaptiveText` | `MGText` | `MGText` | `lib/src/components/adaptive_text.dart` |
| `AdaptiveTwoPane` | `MGTwoPane` | `MGTwoPane` | `lib/src/layouts/adaptive_foldable.dart` |
| `FluidText` | — | `MGFluidText` | `lib/src/typography/fluid_typography.dart` |
| `MagicAccordion` | `MGAccordion` | `MGAccordion` | `lib/src/components/magic_accordion.dart` |
| `MagicAdaptiveApp` | — | `MGApp` | `lib/src/core/magic_adaptive_app.dart` |
| `MagicAdaptiveScope` | — | `MGScope` | `lib/src/core/inherited_magic.dart` |
| `MagicAvatar` | `MGAvatar` | `MGAvatar` | `lib/src/components/magic_avatar.dart` |
| `MagicBadge` | `MGBadge` | `MGBadge` | `lib/src/components/magic_badge.dart` |
| `MagicBreadcrumbs` | `MGBreadcrumbs` | `MGBreadcrumbs` | `lib/src/components/magic_breadcrumbs.dart` |
| `MagicCalendar` | `MGCalendar` | `MGCalendar` | `lib/src/components/magic_calendar.dart` |
| `MagicCarousel` | `MGCarousel` | `MGCarousel` | `lib/src/components/magic_carousel.dart` |
| `MagicCheckboxGroup` | `MGCheckboxGroup` | `MGCheckboxGroup` | `lib/src/components/magic_selection_groups.dart` |
| `MagicChip` | `MGChip` | `MGChip` | `lib/src/components/magic_chip.dart` |
| `MagicContextMenu` | `MGContextMenu` | `MGContextMenu` | `lib/src/components/magic_context_menu.dart` |
| `MagicDataTable` | `MGDataTable` | `MGDataTable` | `lib/src/components/magic_data_table.dart` |
| `MagicDatePickerField` | `MGDatePicker` | `MGDatePicker` | `lib/src/components/magic_date_picker_field.dart` |
| `MagicDebugOverlay` | `MGDebugOverlay` | `MGDebugOverlay` | `lib/src/debug/debug_overlay.dart` |
| `MagicDeviceTile` | `MGDeviceTile` | `MGDeviceTile` | `lib/src/components/magic_device_tile.dart` |
| `MagicDonutChart` | — | `MGDonutChart` | `lib/src/components/magic_donut_chart.dart` |
| `MagicDropdown` | `MGDropdown` | `MGDropdown` | `lib/src/components/magic_dropdown.dart` |
| `MagicEmptyState` | `MGEmptyState` | `MGEmptyState` | `lib/src/components/magic_empty_state.dart` |
| `MagicEnergyFlow` | — | `MGEnergyFlow` | `lib/src/components/magic_energy_flow.dart` |
| `MagicEnergyMeter` | — | `MGEnergyMeter` | `lib/src/components/magic_energy_meter.dart` |
| `MagicEntrance` | `MGEntrance` | `MGEntrance` | `lib/src/components/magic_animations.dart` |
| `MagicGap` | `MGGap` | `MGGap` | `lib/src/extensions/num_extensions.dart` |
| `MagicGapBox` | — | `MGGapBox` | `lib/src/components/magic_stat_card.dart` |
| `MagicIconButton` | `MGIconButton` | `MGIconButton` | `lib/src/components/magic_icon_button.dart` |
| `MagicInfoPill` | `MGInfoPill` | `MGInfoPill` | `lib/src/components/magic_info_pill.dart` |
| `MagicOtpField` | `MGOtpField` | `MGOtpField` | `lib/src/components/magic_otp_field.dart` |
| `MagicPageHeader` | `MGPageHeader` | `MGPageHeader` | `lib/src/components/magic_page_header.dart` |
| `MagicPagination` | `MGPagination` | `MGPagination` | `lib/src/components/magic_pagination.dart` |
| `MagicPanel` | `MGPanel` | `MGPanel` | `lib/src/components/magic_panel.dart` |
| `MagicProductCard` | `MGProductCard` | `MGProductCard` | `lib/src/components/magic_product_card.dart` |
| `MagicProgressBanner` | `MGProgressBanner` | `MGProgressBanner` | `lib/src/components/magic_progress_banner.dart` |
| `MagicPromoBanner` | `MGPromoBanner` | `MGPromoBanner` | `lib/src/components/magic_promo_banner.dart` |
| `MagicRadioGroup` | `MGRadioGroup` | `MGRadioGroup` | `lib/src/components/magic_selection_groups.dart` |
| `MagicResponsiveHero` | `MGHero` | `MGHero` | `lib/src/components/magic_responsive_hero.dart` |
| `MagicScaledBox` | `MGScaledBox` | `MGScaledBox` | `lib/src/layouts/magic_scaled_box.dart` |
| `MagicSearchBar` | `MGSearchBar` | `MGSearchBar` | `lib/src/components/magic_search_bar.dart` |
| `MagicSectionHeader` | `MGSectionHeader` | `MGSectionHeader` | `lib/src/components/magic_section_header.dart` |
| `MagicSegmentedControl` | `MGSegmented` | `MGSegmented` | `lib/src/components/magic_segmented_control.dart` |
| `MagicSkeleton` | `MGSkeleton` | `MGSkeleton` | `lib/src/components/magic_skeleton.dart` |
| `MagicSlider` | `MGSlider` | `MGSlider` | `lib/src/components/magic_slider.dart` |
| `MagicSplitView` | `MGSplitView` | `MGSplitView` | `lib/src/layouts/magic_split_view.dart` |
| `MagicStaggeredList` | `MGStaggeredList` | `MGStaggeredList` | `lib/src/components/magic_animations.dart` |
| `MagicStatCard` | `MGStatCard` | `MGStatCard` | `lib/src/components/magic_stat_card.dart` |
| `MagicStateView` | `MGStateView` | `MGStateView` | `lib/src/components/magic_state_view.dart` |
| `MagicStepper` | `MGStepper` | `MGStepper` | `lib/src/components/magic_stepper.dart` |
| `MagicSwitchTile` | `MGSwitchTile` | `MGSwitchTile` | `lib/src/components/magic_switch_tile.dart` |
| `MagicTabs` | `MGTabs` | `MGTabs` | `lib/src/components/magic_tabs.dart` |
| `MagicTextField` | `MGTextField` | `MGTextField` | `lib/src/components/magic_text_field.dart` |
| `MagicThemeSwitcher` | `MGThemeSwitcher` | `MGThemeSwitcher` | `lib/src/components/magic_theme_switcher.dart` |
| `MagicTimePickerField` | `MGTimePicker` | `MGTimePicker` | `lib/src/components/magic_time_picker_field.dart` |
| `MagicTooltip` | `MGTooltip` | `MGTooltip` | `lib/src/components/magic_tooltip.dart` |
| `MagicTreeView` | `MGTreeView` | `MGTreeView` | `lib/src/components/magic_tree_view.dart` |
| `MagicTrendChart` | `MGTrendChart` | `MGTrendChart` | `lib/src/components/magic_trend_chart.dart` |
| `MagicUiView` | — | `MGUiView` | `lib/src/genui/magic_ui_renderer.dart` |
| `ResponsiveLayout` | `MGLayout` | `MGLayout` | `lib/src/layouts/responsive_layout.dart` |
| `ResponsiveVisibility` | `MGVisibility` | `MGVisibility` | `lib/src/layouts/responsive_visibility.dart` |
| `SliverSmartGrid` | — | `MGSliverGrid` | `lib/src/layouts/smart_grid.dart` |
| `SmartFlex` | `MGFlex` | `MGFlex` | `lib/src/layouts/smart_flex.dart` |
| `SmartFlexItem` | — | `MGFlexItem` | `lib/src/layouts/smart_flex.dart` |
| `SmartGrid` | `MGGrid` | `MGGridView` (keep `MGGrid` deprecated alias) | `lib/src/layouts/smart_grid.dart` |
| `SmartMasonryGrid` | `MGMasonryGrid` | `MGMasonryGrid` | `lib/src/layouts/smart_masonry_grid.dart` |
| `SmartOverflowGuard` | `MGOverflowGuard` | `MGOverflowGuard` | `lib/src/layouts/smart_overflow_guard.dart` |

## Missing / Proposed New Widgets

| Proposed `MG*` Name | Current Status | Notes |
| :--- | :--- | :--- |
| `MGListView` | Not found in `lib/` | No responsive `ListView` wrapper currently exists; propose adding `MGListView` (or `MagicListView` + `MGListView` alias). |
| `MGGridView` | Not found (`MGGrid` exists) | `MGGrid` is `typedef MGGrid = SmartGrid;`. Propose adding `MGGridView` and deprecating `MGGrid` if desired. |
