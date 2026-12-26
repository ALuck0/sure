import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/transaction_filter.dart';
import '../providers/accounts_provider.dart';
import '../providers/categories_provider.dart';
import '../theme/sure_spacing.dart';
import '../theme/sure_tokens.dart';
import 'sure_button.dart';
import 'sure_chip.dart';
import 'sure_section_label.dart';

/// One value the user can filter by.
typedef TransactionFilterOption = ({
  String label,
  bool selected,
  TransactionFilter Function(TransactionFilter current) toggle,
});

/// Every value the user can filter by, given the current [filter].
({
  List<TransactionFilterOption> types,
  List<TransactionFilterOption> accounts,
  List<TransactionFilterOption> categories,
}) transactionFilterOptions(BuildContext context, TransactionFilter filter) {
  final l = AppLocalizations.of(context);
  // Watched so options that load later show up.
  final accounts = context.watch<AccountsProvider>().accounts;
  final categories = context.watch<CategoriesProvider>().categories;

  TransactionFilterOption type(TransactionType type, String label) => (
        label: label,
        selected: filter.types.contains(type),
        toggle: (current) => current.toggleType(type),
      );
  TransactionFilterOption category(String id, String label) => (
        label: label,
        selected: filter.categoryIds.contains(id),
        toggle: (current) => current.toggleCategory(id),
      );

  return (
    types: [
      type(TransactionType.income, l.transactionFormTypeIncome),
      type(TransactionType.expense, l.transactionFormTypeExpense),
      type(TransactionType.transfer, l.transactionsCategoryTransfer),
    ],
    accounts: [
      for (final account in accounts)
        (
          label: account.name,
          selected: filter.accountIds.contains(account.id),
          toggle: (current) => current.toggleAccount(account.id),
        ),
    ],
    categories: [
      category(
        TransactionFilter.uncategorized,
        l.transactionsCategoryUncategorized,
      ),
      for (final c in categories) category(c.id, c.displayName),
    ],
  );
}

/// Opens the filter sheet. Every tap applies at once through [onChanged].
Future<void> showTransactionFilterSheet(
  BuildContext context, {
  required TransactionFilter filter,
  required ValueChanged<TransactionFilter> onChanged,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => _TransactionFilterSheet(
        filter: filter,
        onChanged: onChanged,
      ),
    );

class _TransactionFilterSheet extends StatefulWidget {
  const _TransactionFilterSheet({
    required this.filter,
    required this.onChanged,
  });

  final TransactionFilter filter;
  final ValueChanged<TransactionFilter> onChanged;

  @override
  State<_TransactionFilterSheet> createState() =>
      _TransactionFilterSheetState();
}

class _TransactionFilterSheetState extends State<_TransactionFilterSheet> {
  late TransactionFilter _filter = widget.filter;

  void _update(TransactionFilter filter) {
    setState(() => _filter = filter);
    widget.onChanged(filter);
  }

  Widget _section(String title, List<TransactionFilterOption> options) =>
      Padding(
        padding: const EdgeInsets.only(bottom: SureSpacing.xxl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SureSectionLabel(title),
            const SizedBox(height: SureSpacing.md),
            Wrap(
              spacing: SureSpacing.md,
              runSpacing: SureSpacing.md,
              children: [
                for (final option in options)
                  SureChip(
                    label: option.label,
                    selected: option.selected,
                    onSelected: (_) => _update(option.toggle(_filter)),
                  ),
              ],
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final options = transactionFilterOptions(context, _filter);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.75,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              SureSpacing.xxxl,
              0,
              SureSpacing.md,
              SureSpacing.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l.transactionsFilterTitle,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: SureTokens.weightMedium,
                        ),
                  ),
                ),
                SureButton(
                  label: l.transactionsFilterClearAll,
                  variant: SureButtonVariant.ghost,
                  onPressed: _filter.isEmpty
                      ? null
                      : () => _update(const TransactionFilter()),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                SureSpacing.xxxl,
                SureSpacing.md,
                SureSpacing.xxxl,
                SureSpacing.lg + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _section(l.transactionsFilterType, options.types),
                  if (options.accounts.isNotEmpty)
                    _section(l.transactionsFilterAccount, options.accounts),
                  _section(l.transactionsFilterCategory, options.categories),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
