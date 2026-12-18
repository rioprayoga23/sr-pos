import 'package:flutter/material.dart';
import 'package:sr_pos/core/design_system/components/control/sr_button.dart';
import 'package:sr_pos/core/design_system/components/informative/sr_dialog.dart';
import 'package:sr_pos/core/design_system/components/shared/sr_component_metrics.dart';
import 'package:sr_pos/core/design_system/components/sr_component_size.dart';

/// A compact, reusable confirmation dialog for destructive delete actions.
class SrDeleteConfirmationDialog extends SrDialog {
  SrDeleteConfirmationDialog({
    required super.title,
    required super.message,
    required VoidCallback onCancel,
    required VoidCallback onConfirm,
    String cancelLabel = 'Batal',
    String confirmLabel = 'Ya, Hapus',
    String? semanticLabel,
    double? maxWidth,
    VoidCallback? onClose,
    super.key,
  }) : super(
         semanticLabel: semanticLabel ?? title,
         compact: true,
         maxWidth: maxWidth ?? SrComponentMetrics.confirmationDialogMaxWidth,
         onClose: onClose ?? onCancel,
         actions: [
           SrDialogAction(
             label: cancelLabel,
             variant: SrButtonVariant.secondary,
             size: SrComponentSize.small,
             onPressed: onCancel,
           ),
           SrDialogAction(
             label: confirmLabel,
             variant: SrButtonVariant.destructiveFilled,
             size: SrComponentSize.small,
             onPressed: onConfirm,
           ),
         ],
       );
}

/// Shows a shared delete confirmation and returns `true` only after approval.
Future<bool?> showSrDeleteConfirmationDialog({
  required BuildContext context,
  required String title,
  required String message,
  String cancelLabel = 'Batal',
  String confirmLabel = 'Ya, Hapus',
  String? semanticLabel,
  String? barrierLabel,
  bool barrierDismissible = true,
}) {
  return showSrDialog<bool>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: barrierLabel ?? 'Tutup konfirmasi hapus',
    dialog: SrDeleteConfirmationDialog(
      title: title,
      message: message,
      cancelLabel: cancelLabel,
      confirmLabel: confirmLabel,
      semanticLabel: semanticLabel,
      onCancel: () => closeSrDialog<bool>(context, false),
      onConfirm: () => closeSrDialog<bool>(context, true),
    ),
  );
}
