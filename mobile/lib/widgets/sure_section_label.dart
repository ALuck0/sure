import 'package:flutter/material.dart';

import '../theme/sure_colors.dart';

/// Sure design-system section label — the small uppercase heading above a
/// group of rows or controls, exposed to assistive tech as a header.
class SureSectionLabel extends StatelessWidget {
  const SureSectionLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Text(
          label.toUpperCase(),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: SureColors.of(context).palette.textSecondary,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.4,
              ),
        ),
      );
}
