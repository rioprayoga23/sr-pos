import 'package:flutter/material.dart';
import 'package:sr_pos/core/design_system/design_system.dart';

/// Places the primary fields in Sale forms on one consistent vertical rhythm.
///
/// The default gap is for separate fields/sections. A smaller gap can still be
/// used inside a field group for label, helper, and validation text.
class SaleFormColumn extends StatelessWidget {
  const SaleFormColumn({
    required this.children,
    this.gap = SrSpacing.space16,
    this.includeLeadingGap = false,
    this.mainAxisSize = MainAxisSize.min,
    this.crossAxisAlignment = CrossAxisAlignment.stretch,
    super.key,
  }) : assert(gap >= 0);

  final List<Widget> children;
  final double gap;
  final bool includeLeadingGap;
  final MainAxisSize mainAxisSize;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    final spacedChildren = <Widget>[];
    for (var index = 0; index < children.length; index++) {
      if (index > 0 || includeLeadingGap) {
        spacedChildren.add(SizedBox(height: gap));
      }
      spacedChildren.add(children[index]);
    }

    return Column(
      mainAxisSize: mainAxisSize,
      crossAxisAlignment: crossAxisAlignment,
      children: spacedChildren,
    );
  }
}
