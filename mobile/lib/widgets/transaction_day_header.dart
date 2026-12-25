import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/app_localizations.dart';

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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Semantics(
        header: true,
        child: Text(
          _label(context),
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
