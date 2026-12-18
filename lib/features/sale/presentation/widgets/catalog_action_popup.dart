import 'package:flutter/material.dart';
import 'package:sr_pos/core/design_system/design_system.dart';

class CatalogActionPopup extends StatelessWidget {
  const CatalogActionPopup({
    required this.onEdit,
    required this.onDelete,
    this.onManageStock,
    this.editLabel = 'Edit Bahan',
    this.deleteLabel = 'Hapus Bahan',
    super.key,
  });

  final VoidCallback? onManageStock;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final String editLabel;
  final String deleteLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SrRadii.medium),
        side: BorderSide(color: colors.outlineVariant, width: SrBorders.thin),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onManageStock != null) ...[
            SrListItem(
              title: 'Kelola stok',
              leading: const SrIcon(Icons.inventory_2_outlined),
              size: SrComponentSize.small,
              density: SrListItemDensity.compact,
              semanticLabel: 'Kelola stok: masuk, keluar, lihat riwayat',
              onTap: onManageStock,
            ),
          ],
          SrListItem(
            title: editLabel,
            leading: const SrIcon(Icons.edit_outlined),
            size: SrComponentSize.small,
            density: SrListItemDensity.compact,
            semanticLabel: editLabel,
            onTap: onEdit,
          ),
          const SrDivider(),
          Theme(
            data: Theme.of(
              context,
            ).copyWith(colorScheme: colors.copyWith(onSurface: colors.error)),
            child: SrListItem(
              title: deleteLabel,
              leading: const SrIcon(Icons.delete_outline_rounded),
              size: SrComponentSize.small,
              density: SrListItemDensity.compact,
              semanticLabel: deleteLabel,
              onTap: onDelete,
            ),
          ),
        ],
      ),
    );
  }
}
