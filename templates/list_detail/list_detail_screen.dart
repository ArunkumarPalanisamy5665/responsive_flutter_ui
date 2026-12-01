import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/mg.dart';

/// Item model for [ListDetailTemplateScreen].
@immutable
class ListDetailItem {
  const ListDetailItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.body,
  });

  final String id;
  final String title;
  final String subtitle;
  final String body;
}

/// Copy-and-edit adaptive master-detail screen.
class ListDetailTemplateScreen extends StatelessWidget {
  const ListDetailTemplateScreen({
    super.key,
    this.title = 'Items',
    required this.items,
    this.isLoading = false,
    this.errorText,
    this.emptyTitle = 'No items found',
    this.onRetry,
  });

  final String title;
  final List<ListDetailItem> items;
  final bool isLoading;
  final String? errorText;
  final String emptyTitle;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (errorText != null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(
          child: MGStateView(
            kind: MagicStateKind.error,
            title: errorText!,
            message: '',
            onAction: onRetry,
            actionLabel: onRetry != null ? 'Retry' : null,
          ),
        ),
      );
    }
    if (items.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(
          child: MGEmptyState(title: emptyTitle, message: ''),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: MGMasterDetail<ListDetailItem>(
        master: (context, select) => MGListView.builder(
          itemCount: items.length,
          padding: 12.p,
          gap: 8.h,
          itemBuilder: (context, index) {
            final item = items[index];
            return ListTile(
              title: Text(item.title),
              subtitle: Text(item.subtitle),
              onTap: () => select(item),
            );
          },
        ),
        detailTitle: (item) => item.title,
        detail: (context, item) => MGContainer(
          padding: 20.p,
          child: MGCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                MGText(item.title, fontSize: 22.f, fontWeight: FontWeight.w700),
                8.g,
                MGText(item.body, maxLines: 10),
              ],
            ),
          ),
        ),
        placeholder: (_) => const Center(
          child: MGEmptyState(title: 'Select an item', message: ''),
        ),
      ),
    );
  }
}
