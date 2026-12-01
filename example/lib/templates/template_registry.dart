import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// Whether a template has been built yet, and if not, why.
enum TemplateStatus {
  /// Implemented with real widgets and covered by tests.
  ready,

  /// The brief for this template is a set of reference images that were
  /// not supplied. Nothing is drawn for it, on purpose.
  awaitingReference,
}

/// One entry in the template gallery.
@immutable
class MagicTemplate {
  const MagicTemplate({
    required this.id,
    required this.title,
    required this.summary,
    required this.requirements,
    required this.status,
    this.builder,
    this.preferredPreset = MagicPreset.modern,
    this.preferredBrightness,
  });

  final String id;
  final String title;
  final String summary;

  /// What the brief asked this template to contain, shown verbatim in the
  /// placeholder so the gap is visible rather than implied.
  final List<String> requirements;

  final TemplateStatus status;

  /// Null while [status] is [TemplateStatus.awaitingReference].
  final WidgetBuilder? builder;

  final MagicPreset preferredPreset;

  /// Set when a template is specifically a dark design.
  final Brightness? preferredBrightness;

  bool get isReady => status == TemplateStatus.ready && builder != null;
}

/// The six premium templates from the brief.
///
/// Each is declared here with its real requirements. Five of the six are
/// marked [TemplateStatus.awaitingReference] because the brief names six
/// reference images as "the primary visual design references" and those
/// images were not supplied. Inventing a design and calling it a
/// reconstruction of a reference nobody has seen would be worse than an
/// empty slot, so the slot stays empty and says what it needs.
const List<MagicTemplate> kTemplates = <MagicTemplate>[
  MagicTemplate(
    id: 'fintech',
    title: 'Fintech & banking',
    summary: 'Balances, income and expense, transactions, transfers.',
    status: TemplateStatus.awaitingReference,
    preferredPreset: MagicPreset.premiumSaaS,
    requirements: <String>[
      'Account balance cards',
      'Income and expense summaries',
      'Recent transactions',
      'Payment and transfer actions',
      'Financial statistics',
      'Responsive dashboard cards',
    ],
  ),
  MagicTemplate(
    id: 'saas',
    title: 'SaaS & analytics',
    summary: 'Sidebar navigation, KPIs, charts, data tables, filters.',
    status: TemplateStatus.awaitingReference,
    preferredPreset: MagicPreset.premiumSaaS,
    requirements: <String>[
      'Responsive sidebar navigation',
      'KPI and metrics cards',
      'Analytics charts',
      'Data tables',
      'Date filters',
      'Desktop and mobile navigation adaptation',
    ],
  ),
  MagicTemplate(
    id: 'ecommerce',
    title: 'E-commerce',
    summary: 'Product grid, search and filters, cart, product detail.',
    status: TemplateStatus.awaitingReference,
    preferredPreset: MagicPreset.modern,
    requirements: <String>[
      'Product listing grids',
      'Product images',
      'Search and category filters',
      'Pricing and discount badges',
      'Shopping cart',
      'Product detail screens',
    ],
  ),
  MagicTemplate(
    id: 'chat',
    title: 'Chat & social',
    summary: 'Conversations beside messages, adaptive master-detail.',
    status: TemplateStatus.awaitingReference,
    preferredPreset: MagicPreset.modern,
    requirements: <String>[
      'Conversation list with avatars and unread indicators',
      'Message bubbles and timestamps',
      'Chat input',
      'Search',
      'Mobile: selecting a conversation opens the chat screen',
      'Tablet and desktop: list and chat side by side',
    ],
  ),
  MagicTemplate(
    id: 'healthcare',
    title: 'Healthcare & booking',
    summary: 'Doctor profiles, calendar, time slots, confirmation.',
    status: TemplateStatus.awaitingReference,
    preferredPreset: MagicPreset.minimal,
    requirements: <String>[
      'Doctor profiles',
      'Appointment cards',
      'Booking calendar',
      'Time-slot selection',
      'Appointment history',
      'Search and filters',
    ],
  ),
  MagicTemplate(
    id: 'dark_admin',
    title: 'Premium dark admin',
    summary: 'Dark enterprise dashboard with violet accents.',
    status: TemplateStatus.awaitingReference,
    preferredPreset: MagicPreset.premiumSaaS,
    preferredBrightness: Brightness.dark,
    requirements: <String>[
      'Premium dark surfaces',
      'Refined violet accents',
      'Dashboard metrics',
      'Navigation sidebar',
      'Analytics visualisations',
      'Responsive desktop and mobile layouts',
    ],
  ),
];

MagicTemplate templateById(String id) =>
    kTemplates.firstWhere((t) => t.id == id);
