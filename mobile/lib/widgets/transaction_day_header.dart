import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/app_localizations.dart';
import '../theme/sure_spacing.dart';
import 'sure_section_label.dart';

/// Header above one day's transactions: "Today", "Yesterday", or the date.
class TransactionDayHeader extends StatelessWidget {
  const TransactionDayHeader(this.day, {super.key, this.clock});

  /// Null when the transactions' date can't be read.
  final DateTime? day;

  /// Source of "today"; injectable for tests.
  final DateTime Function()? clock;

  String _label(BuildContext context) {
    final l = AppLocalizations.of(context);
    final day = this.day;
    if (day == null) return l.transactionsDayUnknown;

    final now = (clock ?? DateTime.now)();
    if (day == DateTime(now.year, now.month, now.day)) {
      return l.transactionsDayToday;
    }
    if (day == DateTime(now.year, now.month, now.day - 1)) {
      return l.transactionsDayYesterday;
    }
    final locale = Localizations.localeOf(context).toString();
    return day.year == now.year
        ? DateFormat.MMMd(locale).format(day)
        : DateFormat.yMMMd(locale).format(day);
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: SureSpacing.md),
        child: SureSectionLabel(_label(context)),
      );
}
