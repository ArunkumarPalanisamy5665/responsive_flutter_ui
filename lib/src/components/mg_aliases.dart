import 'package:flutter/material.dart';

import '../core/config.dart';
import '../core/inherited_magic.dart';
import '../core/magic_adaptive.dart';
import '../core/magic_adaptive_app.dart';
import '../debug/debug_overlay.dart';
import '../design/design_presets.dart';
import '../design/tone.dart';
import '../extensions/num_extensions.dart';
import '../typography/fluid_typography.dart';
import '../layouts/adaptive_container.dart';
import '../layouts/adaptive_dialog.dart';
import '../layouts/adaptive_foldable.dart';
import '../layouts/adaptive_master_detail.dart';
import '../layouts/adaptive_scaffold.dart';
import '../layouts/magic_grid_view.dart';
import '../layouts/magic_list_view.dart';
import '../layouts/magic_scaled_box.dart';
import '../layouts/magic_split_view.dart';
import '../layouts/responsive_layout.dart';
import '../layouts/responsive_visibility.dart';
import '../layouts/smart_flex.dart';
import '../layouts/smart_grid.dart';
import '../layouts/smart_masonry_grid.dart';
import '../layouts/smart_overflow_guard.dart';
import 'adaptive_button.dart';
import 'adaptive_card.dart';
import 'adaptive_image.dart';
import 'adaptive_text.dart';
import 'magic_accordion.dart';
import 'magic_animations.dart';
import 'magic_avatar.dart';
import 'magic_badge.dart';
import 'magic_bottom_sheet.dart';
import 'magic_breadcrumbs.dart';
import 'magic_calendar.dart';
import 'magic_carousel.dart';
import 'magic_chip.dart';
import 'magic_command_bar.dart';
import 'magic_context_menu.dart';
import 'magic_data_table.dart';
import 'magic_date_picker_field.dart';
import 'magic_device_tile.dart';
import 'magic_donut_chart.dart';
import 'magic_dropdown.dart';
import 'magic_empty_state.dart';
import 'magic_energy_flow.dart';
import 'magic_energy_meter.dart';
import 'magic_icon_button.dart';
import 'magic_info_pill.dart';
import 'magic_otp_field.dart';
import 'magic_page_header.dart';
import 'magic_pagination.dart';
import 'magic_panel.dart';
import 'magic_popover.dart';
import 'magic_product_card.dart';
import 'magic_progress_banner.dart';
import 'magic_promo_banner.dart';
import 'magic_responsive_hero.dart';
import 'magic_search_bar.dart';
import 'magic_section_header.dart';
import 'magic_segmented_control.dart';
import 'magic_selection_groups.dart';
import 'magic_skeleton.dart';
import 'magic_slider.dart';
import 'magic_stat_card.dart';
import 'magic_state_view.dart';
import 'magic_stepper.dart';
import 'magic_switch_tile.dart';
import 'magic_tabs.dart';
import 'magic_text_field.dart';
import 'magic_theme_switcher.dart';
import 'magic_time_picker_field.dart';
import 'magic_toast.dart';
import 'magic_tooltip.dart';
import 'magic_tree_view.dart';
import 'magic_trend_chart.dart';

// ---------------------------------------------------------------------------
// Short `MG*` aliases for fast, developer-friendly usage.
// ---------------------------------------------------------------------------

// Pack 1: Layout & Navigation
typedef MGApp = MagicAdaptiveApp;
typedef MGScope = MagicAdaptiveScope;
typedef MGAdaptive = MagicAdaptive;
typedef MGConfig = MagicAdaptiveConfig;
typedef MGScaffold = AdaptiveScaffold;
typedef MGContainer = AdaptiveContainer;
typedef MGLayout = ResponsiveLayout;
typedef MGVisibility = ResponsiveVisibility;
typedef MGOverflowGuard = SmartOverflowGuard;
typedef MGGap = MagicGap;
typedef MGGapBox = MagicGapBox;
typedef MGMasterDetail<T> = AdaptiveMasterDetail<T>;
typedef MGTwoPane = AdaptiveTwoPane;
@Deprecated('Use MGGridView or SmartGrid instead')
typedef MGGrid = SmartGrid;
typedef MGSliverGrid = SliverSmartGrid;
typedef MGGridView = MagicGridView;
typedef MGListView = MagicListView;
typedef MGMasonryGrid = SmartMasonryGrid;
typedef MGFlex = SmartFlex;
typedef MGFlexItem = SmartFlexItem;
typedef MGSplitView = MagicSplitView;
typedef MGScaledBox = MagicScaledBox;
typedef MGPageHeader = MagicPageHeader;
typedef MGHero = MagicResponsiveHero;
typedef MGBreadcrumbs = MagicBreadcrumbs;
typedef MGTreeView = MagicTreeView;

// Pack 2: Buttons & Selection
typedef MGButton = AdaptiveButton;
typedef MGIconButton = MagicIconButton;
typedef MGSegmented<T> = MagicSegmentedControl<T>;
typedef MGTabs = MagicTabs;
typedef MGChip = MagicChip;
typedef MGStepper = MagicStepper;

// Pack 3: Inputs & Pickers
typedef MGTextField = MagicTextField;
typedef MGSearchBar = MagicSearchBar;
typedef MGDropdown<T> = MagicDropdown<T>;
typedef MGOtpField = MagicOtpField;
typedef MGSwitchTile = MagicSwitchTile;
typedef MGSlider = MagicSlider;
typedef MGDatePicker = MagicDatePickerField;
typedef MGTimePicker = MagicTimePickerField;
typedef MGCalendar = MagicCalendar;
typedef MGCheckboxGroup<T> = MagicCheckboxGroup<T>;
typedef MGRadioGroup<T> = MagicRadioGroup<T>;

// Pack 4: Surfaces, Display & Data
typedef MGCard = AdaptiveCard;
typedef MGPanel = MagicPanel;
typedef MGText = AdaptiveText;
typedef MGFluidText = FluidText;
typedef MGImage = AdaptiveImage;
typedef MGAvatar = MagicAvatar;
typedef MGBadge = MagicBadge;
typedef MGStatCard = MagicStatCard;
typedef MGProductCard = MagicProductCard;
typedef MGPromoBanner = MagicPromoBanner;
typedef MGProgressBanner = MagicProgressBanner;
typedef MGInfoPill = MagicInfoPill;
typedef MGSectionHeader = MagicSectionHeader;
typedef MGDataTable<T> = MagicDataTable<T>;
typedef MGPagination = MagicPagination;
typedef MGAccordion = MagicAccordion;
typedef MGCarousel = MagicCarousel;
typedef MGTrendChart = MagicTrendChart;
typedef MGDonutChart = MagicDonutChart;
typedef MGEnergyFlow = MagicEnergyFlow;
typedef MGEnergyMeter = MagicEnergyMeter;
typedef MGDeviceTile = MagicDeviceTile;

// Pack 5: Feedback, Overlays & Popups
typedef MGSkeleton = MagicSkeleton;
typedef MGStateView = MagicStateView;
typedef MGEmptyState = MagicEmptyState;
typedef MGToast = MagicToast;
typedef MGTooltip = MagicTooltip;
typedef MGContextMenu = MagicContextMenu;
typedef MGDialog = AdaptiveDialog;
typedef MGBottomSheet = MagicBottomSheet;

// Pack 6: Theme, Motion & Debug
typedef MGTheme = MagicThemeFactory;
typedef MGPreset = MagicPreset;
typedef MGTone = MagicTone;
typedef MGThemeSwitcher = MagicThemeSwitcher;
typedef MGEntrance = MagicEntrance;
typedef MGStaggeredList = MagicStaggeredList;
typedef MGDebugOverlay = MagicDebugOverlay;

/// Unified short-name entrypoints for all popups, sheets, menus, and toasts.
class MGPopup {
  MGPopup._();

  /// Opens an adaptive bottom sheet (mobile) or centered modal dialog (desktop).
  static Future<T?> sheet<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    String? title,
    double maxWidth = 540,
  }) =>
      showMagicBottomSheet<T>(
        context,
        builder: builder,
        title: title,
        maxWidth: maxWidth,
      );

  /// Opens an anchored floating popover card below [anchorContext].
  static Future<T?> popover<T>(
    BuildContext anchorContext, {
    required WidgetBuilder builder,
    double width = 260,
  }) =>
      showMagicPopover<T>(anchorContext, builder: builder, width: width);

  /// Opens a Cmd+K / Ctrl+K command palette dialog.
  static Future<void> commandBar(
    BuildContext context, {
    required List<MagicCommandItem> commands,
    String hintText = 'Type a command or search...',
  }) =>
      showMagicCommandBar(context, commands: commands, hintText: hintText);

  /// Opens a right-click / long-press context menu at [globalPosition].
  static Future<void> contextMenu(
    BuildContext context, {
    required Offset globalPosition,
    required List<MagicContextAction> actions,
  }) =>
      showMagicContextMenu(
        context,
        globalPosition: globalPosition,
        actions: actions,
      );

  /// Shows a semantic toast/snackbar notification.
  static void toast(
    BuildContext context, {
    required String message,
    MagicTone tone = MagicTone.info,
    IconData? icon,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 3),
  }) =>
      MagicToast.show(
        context,
        message: message,
        tone: tone,
        icon: icon,
        actionLabel: actionLabel,
        onAction: onAction,
        duration: duration,
      );
}
