import 'category.dart';
import 'transaction.dart';

enum TransactionType { income, expense, transfer }

/// Filters for a transaction list. Values within one filter are alternatives;
/// different filters combine. An empty filter lets everything through.
class TransactionFilter {
  final Set<String> accountIds;
  final Set<String> categoryIds;
  final Set<TransactionType> types;

  const TransactionFilter({
    this.accountIds = const {},
    this.categoryIds = const {},
    this.types = const {},
  });

  /// Stands in for a category id to match transactions without a category.
  static const uncategorized = 'uncategorized';

  // Mirrors Transaction::UNCATEGORIZED_EXCLUDED_KINDS on the server.
  static const _uncategorizedExcludedKinds = {'funds_movement', 'cc_payment'};

  bool get isEmpty =>
      accountIds.isEmpty && categoryIds.isEmpty && types.isEmpty;

  static TransactionType _typeOf(Transaction transaction) {
    if (transaction.isTransfer) return TransactionType.transfer;
    return transaction.isIncome
        ? TransactionType.income
        : TransactionType.expense;
  }

  /// The matching items of [transactions]. As on the web, choosing a parent
  /// category also matches its subcategories, looked up in [categories], and
  /// split parents are left out: their children carry the amounts.
  List<T> apply<T extends Transaction>(
    List<T> transactions, {
    required List<Category> categories,
  }) {
    if (isEmpty) return transactions;
    final matchingCategoryIds = {
      ...categoryIds,
      for (final category in categories)
        if (categoryIds.contains(category.parent?.id)) category.id,
    };

    bool matchesCategory(T transaction) {
      if (categoryIds.isEmpty) return true;
      if (transaction.categoryId == null) {
        return categoryIds.contains(uncategorized) &&
            !_uncategorizedExcludedKinds.contains(transaction.kind);
      }
      return matchingCategoryIds.contains(transaction.categoryId);
    }

    return [
      for (final transaction in transactions)
        if (transaction.splitParent != true &&
            (accountIds.isEmpty ||
                accountIds.contains(transaction.accountId)) &&
            (types.isEmpty || types.contains(_typeOf(transaction))) &&
            matchesCategory(transaction))
          transaction,
    ];
  }

  TransactionFilter toggleAccount(String id) => TransactionFilter(
        accountIds: _toggled(accountIds, id),
        categoryIds: categoryIds,
        types: types,
      );

  TransactionFilter toggleCategory(String id) => TransactionFilter(
        accountIds: accountIds,
        categoryIds: _toggled(categoryIds, id),
        types: types,
      );

  TransactionFilter toggleType(TransactionType type) => TransactionFilter(
        accountIds: accountIds,
        categoryIds: categoryIds,
        types: _toggled(types, type),
      );

  static Set<T> _toggled<T>(Set<T> values, T value) =>
      values.contains(value) ? values.difference({value}) : {...values, value};
}
