import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/account.dart';
import '../models/category.dart' as models;
import '../models/transaction_filter.dart';
import '../theme/sure_spacing.dart';
import '../theme/sure_tokens.dart';
import 'sure_button.dart';
import 'sure_chip.dart';
import 'sure_section_label.dart';

String transactionTypeLabel(AppLocalizations l, TransactionType type) =>
    switch (type) {
      TransactionType.income => l.transactionFormTypeIncome,
      TransactionType.expense => l.transactionFormTypeExpense,
      TransactionType.transfer => l.transactionsCategoryTransfer,
    };

/// Opens the filter sheet. Every tap applies at once through [onChanged].
Future<void> showTransactionFilterSheet(
  BuildContext context, {
  required TransactionFilter filter,
  required List<Account> accounts,
  required List<models.Category> categories,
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
        accounts: accounts,
        categories: categories,
        onChanged: onChanged,
      ),
    );

class _TransactionFilterSheet extends StatefulWidget {
  const _TransactionFilterSheet({
    required this.filter,
    required this.accounts,
    required this.categories,
    required this.onChanged,
  });

  final TransactionFilter filter;
  final List<Account> accounts;
  final List<models.Category> categories;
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

  Widget _section(String title, List<Widget> chips) => Padding(
        padding: const EdgeInsets.only(bottom: SureSpacing.xxl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SureSectionLabel(title),
            const SizedBox(height: SureSpacing.md),
            Wrap(
              spacing: SureSpacing.md,
              runSpacing: SureSpacing.md,
              children: chips,
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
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
              padding: const EdgeInsets.fromLTRB(
                SureSpacing.xxxl,
                SureSpacing.md,
                SureSpacing.xxxl,
                SureSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _section(l.transactionsFilterType, [
                    for (final type in TransactionType.values)
                      SureChip(
                        label: transactionTypeLabel(l, type),
                        selected: _filter.types.contains(type),
                        onSelected: (_) => _update(_filter.toggleType(type)),
                      ),
                  ]),
                  if (widget.accounts.isNotEmpty)
                    _section(l.transactionsFilterAccount, [
                      for (final account in widget.accounts)
                        SureChip(
                          label: account.name,
                          selected: _filter.accountIds.contains(account.id),
                          onSelected: (_) =>
                              _update(_filter.toggleAccount(account.id)),
                        ),
                    ]),
                  _section(l.transactionsFilterCategory, [
                    SureChip(
                      label: l.transactionsCategoryUncategorized,
                      selected: _filter.categoryIds
                          .contains(TransactionFilter.uncategorized),
                      onSelected: (_) => _update(_filter
                          .toggleCategory(TransactionFilter.uncategorized)),
                    ),
                    for (final category in widget.categories)
                      SureChip(
                        label: category.displayName,
                        selected: _filter.categoryIds.contains(category.id),
                        onSelected: (_) =>
                            _update(_filter.toggleCategory(category.id)),
                      ),
                  ]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
