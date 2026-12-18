import 'package:flutter/material.dart';
import 'package:sr_pos/core/design_system/design_system.dart';
import 'package:sr_pos/features/sale/domain/models/catalog_ingredient.dart';

/// Shared row treatment for stock movements and ingredient purchases.
class CatalogIngredientHistoryItem extends StatelessWidget {
  const CatalogIngredientHistoryItem({
    required this.title,
    required this.subtitle,
    required this.valueLabel,
    required this.direction,
    required this.semanticLabel,
    required this.onTap,
    this.showDivider = true,
    super.key,
  });

  final String title;
  final String subtitle;
  final String valueLabel;
  final CatalogStockMovementDirection direction;
  final String semanticLabel;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final movementColor = switch (direction) {
      CatalogStockMovementDirection.increase => context.srStatusColors.success,
      CatalogStockMovementDirection.decrease => colors.error,
      CatalogStockMovementDirection.unchanged => colors.onSurfaceVariant,
    };
    final movementIcon = switch (direction) {
      CatalogStockMovementDirection.increase =>
        Icons.add_circle_outline_rounded,
      CatalogStockMovementDirection.decrease =>
        Icons.remove_circle_outline_rounded,
      CatalogStockMovementDirection.unchanged => Icons.fact_check_outlined,
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SrListItem(
          title: title,
          subtitle: subtitle,
          leading: SrIcon(
            movementIcon,
            size: SrIconSize.small,
            color: movementColor,
          ),
          trailing: Expanded(
            child: Text(
              valueLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: SrTypography.actionMedium.copyWith(color: movementColor),
            ),
          ),
          semanticLabel: semanticLabel,
          onTap: onTap,
          size: SrComponentSize.small,
        ),
        if (showDivider) const SrDivider(),
      ],
    );
  }
}
