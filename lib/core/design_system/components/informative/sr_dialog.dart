import 'dart:async';

import 'package:flutter/material.dart';

import 'package:sr_pos/core/design_system/components/assets/sr_icon.dart';
import 'package:sr_pos/core/design_system/components/control/sr_button.dart';
import 'package:sr_pos/core/design_system/components/shared/sr_component_metrics.dart';
import 'package:sr_pos/core/design_system/components/sr_component_size.dart';
import 'package:sr_pos/core/design_system/foundations/sr_motion.dart';
import 'package:sr_pos/core/design_system/foundations/sr_radii.dart';
import 'package:sr_pos/core/design_system/foundations/sr_sizing.dart';
import 'package:sr_pos/core/design_system/foundations/sr_spacing.dart';
import 'package:sr_pos/core/design_system/foundations/sr_typography.dart';
import 'package:sr_pos/core/design_system/theme/sr_theme_context.dart';

enum SrDialogActionLayout { automatic, horizontal, vertical }

@immutable
final class SrDialogAction {
  const SrDialogAction({
    required this.label,
    required this.onPressed,
    this.variant = SrButtonVariant.primary,
    this.semanticLabel,
    this.size = SrComponentSize.medium,
    this.leadingIcon,
  });

  final String label;
  final VoidCallback? onPressed;
  final SrButtonVariant variant;
  final String? semanticLabel;
  final SrComponentSize size;
  final Widget? leadingIcon;
}

class SrDialog extends StatelessWidget {
  const SrDialog({
    required this.title,
    required this.actions,
    this.message,
    this.header,
    this.titleTrailing,
    this.semanticLabel,
    this.children = const [],
    this.onClose,
    this.closeSemanticLabel = 'Tutup dialog',
    this.compact = false,
    this.actionLayout = SrDialogActionLayout.automatic,
    this.maxWidth,
    super.key,
  }) : assert(actions.length >= 1 && actions.length <= 3),
       assert(maxWidth == null || maxWidth >= SrSizing.size40 * 7);

  final String title;
  final String? message;
  final Widget? header;
  final Widget? titleTrailing;
  final List<Widget> children;
  final Iterable<SrDialogAction> actions;
  final String? semanticLabel;

  /// Optional close affordance placed in the dialog's upper-right corner.
  final VoidCallback? onClose;

  /// Accessible label and tooltip shown for the optional close affordance.
  final String closeSemanticLabel;

  /// Reduces dialog insets and section spacing for denser workflows.
  final bool compact;

  /// Controls whether dialog actions are arranged in a row or a column.
  /// Automatic gives one action the full width, keeps two in a row, and stacks
  /// three actions.
  final SrDialogActionLayout actionLayout;

  /// Optional per-dialog width cap; defaults to the shared dialog width.
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final contentPadding = compact ? SrSpacing.space16 : SrSpacing.space24;
    final headerSpacing = compact ? SrSpacing.space8 : SrSpacing.space16;
    final contentSpacing = compact ? SrSpacing.space4 : SrSpacing.space8;
    final actionSpacing = compact ? SrSpacing.space12 : SrSpacing.space24;
    final dialogActions = actions.toList(growable: false);
    final actionsAreHorizontal = switch (actionLayout) {
      SrDialogActionLayout.automatic => dialogActions.length == 2,
      SrDialogActionLayout.horizontal => true,
      SrDialogActionLayout.vertical => false,
    };

    return Semantics(
      label: semanticLabel,
      namesRoute: true,
      scopesRoute: true,
      container: true,
      explicitChildNodes: true,
      child: Dialog(
        backgroundColor: colors.surface,
        insetPadding: EdgeInsets.symmetric(
          horizontal: compact ? SrSpacing.space16 : SrSpacing.space40,
          vertical: SrSpacing.space24,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SrRadii.large),
        ),
        constraints: BoxConstraints(
          minWidth: SrSizing.size40 * 7,
          maxWidth: maxWidth ?? SrComponentMetrics.dialogMaxWidth,
          maxHeight:
              MediaQuery.sizeOf(context).height -
              MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Stack(
          children: [
            Padding(
              padding: EdgeInsets.all(contentPadding),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (header != null) ...[
                    Align(child: header),
                    SizedBox(height: headerSpacing),
                  ],
                  if (titleTrailing == null)
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: SrTypography.heading2.copyWith(
                        color: colors.onSurface,
                      ),
                    )
                  else
                    Center(
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: SrSpacing.space4,
                        children: [
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: SrTypography.heading2.copyWith(
                              color: colors.onSurface,
                            ),
                          ),
                          titleTrailing!,
                        ],
                      ),
                    ),
                  if (message != null || children.isNotEmpty) ...[
                    Flexible(
                      fit: FlexFit.loose,
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (message case final dialogMessage?) ...[
                              SizedBox(height: contentSpacing),
                              Text(
                                dialogMessage,
                                textAlign: TextAlign.center,
                                style: SrTypography.bodyMedium.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                            for (final child in children) ...[
                              SizedBox(height: contentSpacing),
                              child,
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                  SizedBox(height: actionSpacing),
                  if (actionsAreHorizontal)
                    Row(
                      children: [
                        for (final (index, action)
                            in dialogActions.indexed) ...[
                          if (index > 0)
                            const SizedBox(width: SrSpacing.space8),
                          Expanded(child: _ActionButton(action: action)),
                        ],
                      ],
                    )
                  else
                    ...dialogActions.indexed.map((entry) {
                      return Padding(
                        padding: EdgeInsets.only(
                          top: entry.$1 == 0 ? 0 : SrSpacing.space8,
                        ),
                        child: _ActionButton(action: entry.$2),
                      );
                    }),
                ],
              ),
            ),
            if (onClose != null)
              Positioned(
                top: 0,
                right: 0,
                child: IconButton(
                  onPressed: onClose,
                  tooltip: closeSemanticLabel,
                  constraints: const BoxConstraints(
                    minWidth: SrSizing.minimumTouchTarget,
                    minHeight: SrSizing.minimumTouchTarget,
                  ),
                  padding: EdgeInsets.zero,
                  icon: SrIcon(
                    Icons.close_rounded,
                    size: SrIconSize.medium,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.action});

  final SrDialogAction action;

  @override
  Widget build(BuildContext context) {
    return SrButton(
      label: action.label,
      onPressed: action.onPressed,
      variant: action.variant,
      leadingIcon: action.leadingIcon,
      semanticLabel: action.semanticLabel,
      size: action.size,
      expand: true,
    );
  }
}

Future<T?> showSrDialog<T>({
  required BuildContext context,
  required SrDialog dialog,
  bool barrierDismissible = false,
  String? barrierLabel,
}) {
  if (!context.mounted) return Future<T?>.value();

  final navigator = Navigator.of(context, rootNavigator: true);
  final activeStack = _activeSrDialogStacks[navigator];
  if (activeStack != null) {
    return activeStack.push<T>(
      dialog: dialog,
      barrierDismissible: barrierDismissible,
      barrierLabel: barrierLabel,
    );
  }

  final dialogStack = _SrDialogStackController(
    navigator: navigator,
    rootDialog: dialog,
    rootBarrierDismissible: barrierDismissible,
    rootBarrierLabel: barrierLabel,
  );
  _activeSrDialogStacks[navigator] = dialogStack;

  return showGeneralDialog<T>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: false,
    barrierColor: Colors.transparent,
    pageBuilder: (context, animation, secondaryAnimation) =>
        _SrDialogStackHost(controller: dialogStack),
    transitionDuration: SrMotion.fast,
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: SrMotion.standardCurve,
        ),
        child: child,
      );
    },
  ).whenComplete(() {
    if (identical(_activeSrDialogStacks[navigator], dialogStack)) {
      _activeSrDialogStacks[navigator] = null;
    }
    dialogStack.dispose();
  });
}

/// Closes the active [SrDialog], returning [result] to its caller.
///
/// If a dialog opened another dialog with [showSrDialog], only the top dialog
/// is closed and the previous one is restored. Use this instead of
/// `Navigator.pop` for actions inside an `SrDialog`.
void closeSrDialog<T>(BuildContext context, [T? result]) {
  if (!context.mounted) return;

  final navigator = Navigator.of(context, rootNavigator: true);
  final activeStack = _activeSrDialogStacks[navigator];
  if (activeStack != null) {
    activeStack.closeTop(result);
    return;
  }

  navigator.pop<T>(result);
}

/// Closes the active dialog and any nested dialogs in one operation.
///
/// Use this when a nested workflow hands control back to the underlying
/// screen instead of restoring a previous dialog.
void closeAllSrDialogs(BuildContext context) {
  if (!context.mounted) return;

  final navigator = Navigator.of(context, rootNavigator: true);
  final activeStack = _activeSrDialogStacks[navigator];
  if (activeStack != null) {
    activeStack.closeAll();
    return;
  }

  if (navigator.canPop()) navigator.pop<void>();
}

final _activeSrDialogStacks = Expando<_SrDialogStackController>();

class _SrDialogStackController extends ChangeNotifier {
  _SrDialogStackController({
    required this.navigator,
    required SrDialog rootDialog,
    required bool rootBarrierDismissible,
    required String? rootBarrierLabel,
  }) : _entries = [
         _SrDialogStackEntry(
           dialog: rootDialog,
           barrierDismissible: rootBarrierDismissible,
           barrierLabel: rootBarrierLabel,
         ),
       ];

  final NavigatorState navigator;
  final List<_SrDialogStackEntry> _entries;

  int get length => _entries.length;
  _SrDialogStackEntry get activeEntry => _entries.last;
  List<_SrDialogStackEntry> get entries => List.unmodifiable(_entries);

  Future<T?> push<T>({
    required SrDialog dialog,
    required bool barrierDismissible,
    required String? barrierLabel,
  }) {
    final completer = Completer<T?>();
    FocusManager.instance.primaryFocus?.unfocus();
    _entries.add(
      _SrDialogStackEntry(
        dialog: dialog,
        barrierDismissible: barrierDismissible,
        barrierLabel: barrierLabel,
        complete: (result) => completer.complete(result as T?),
      ),
    );
    notifyListeners();
    return completer.future;
  }

  void closeTop<T>([T? result]) {
    if (_entries.isEmpty) return;
    if (_entries.length > 1) {
      final closedEntry = _entries.removeLast();
      closedEntry.complete?.call(result);
      notifyListeners();
      return;
    }

    navigator.pop<T>(result);
  }

  void closeAll() {
    if (_entries.isEmpty) return;
    for (final entry in _entries.skip(1)) {
      entry.complete?.call(null);
    }
    _entries.clear();
    navigator.pop<void>();
  }

  void dismissFromBarrier() {
    if (activeEntry.barrierDismissible) closeTop<Object?>();
  }

  void dismissForBackNavigation() {
    if (_entries.length > 1) closeTop<Object?>();
  }

  @override
  void dispose() {
    for (final entry in _entries.skip(1)) {
      entry.complete?.call(null);
    }
    _entries.clear();
    super.dispose();
  }
}

class _SrDialogStackEntry {
  _SrDialogStackEntry({
    required this.dialog,
    required this.barrierDismissible,
    required this.barrierLabel,
    this.complete,
  });

  final SrDialog dialog;
  final bool barrierDismissible;
  final String? barrierLabel;
  final void Function(Object?)? complete;
  final Key key = UniqueKey();
}

class _SrDialogStackHost extends StatelessWidget {
  const _SrDialogStackHost({required this.controller});

  final _SrDialogStackController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final entries = controller.entries;
        if (entries.isEmpty) return const SizedBox.shrink();
        final activeIndex = entries.length - 1;
        final activeEntry = entries[activeIndex];

        return PopScope<Object?>(
          canPop: entries.length == 1,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) controller.dismissForBackNavigation();
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              ModalBarrier(
                color: context.srColors.overlay,
                dismissible: activeEntry.barrierDismissible,
                onDismiss: controller.dismissFromBarrier,
                semanticsLabel:
                    activeEntry.barrierLabel ??
                    MaterialLocalizations.of(context).modalBarrierDismissLabel,
              ),
              for (final (index, entry) in entries.indexed)
                Positioned.fill(
                  child: Offstage(
                    offstage: index != activeIndex,
                    child: TickerMode(
                      enabled: index == activeIndex,
                      child: KeyedSubtree(
                        key: entry.key,
                        child: SafeArea(child: entry.dialog),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
