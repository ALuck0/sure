import 'package:flutter_test/flutter_test.dart';
import 'package:sure_mobile/models/category.dart';
import 'package:sure_mobile/models/transaction.dart';
import 'package:sure_mobile/models/transaction_filter.dart';

Transaction _transaction(
  String name, {
  String account = 'checking',
  String nature = 'expense',
  String? category,
  String? kind,
  bool? splitParent,
}) =>
    Transaction(
      id: name,
      accountId: account,
      name: name,
      date: '2026-12-22',
      amount: r'$1.00',
      currency: 'USD',
      nature: nature,
      categoryId: category,
      kind: kind,
      splitParent: splitParent,
    );

void main() {
  final food = Category(id: 'food', name: 'Food');
  final coffee = Category(id: 'coffee', name: 'Coffee', parent: food);

  final all = [
    _transaction('lunch', category: 'food'),
    _transaction('latte', category: 'coffee', account: 'card'),
    _transaction('salary', nature: 'income'),
    _transaction('card payment', kind: 'cc_payment', nature: 'income'),
    _transaction('mortgage', kind: 'loan_payment'),
  ];

  List<String> names(TransactionFilter filter) =>
      filter.apply(all, categories: [food, coffee]).map((t) => t.name).toList();

  test('an empty filter lets everything through', () {
    expect(const TransactionFilter().isEmpty, isTrue);
    expect(names(const TransactionFilter()), all.map((t) => t.name));
  });

  test('filters by account', () {
    expect(names(const TransactionFilter(accountIds: {'card'})), ['latte']);
  });

  test('a parent category includes its subcategories, not the reverse', () {
    expect(names(const TransactionFilter(categoryIds: {'food'})),
        ['lunch', 'latte']);
    expect(names(const TransactionFilter(categoryIds: {'coffee'})), ['latte']);
  });

  test('uncategorized leaves out card payments, like the web app', () {
    expect(
      names(const TransactionFilter(
        categoryIds: {TransactionFilter.uncategorized},
      )),
      ['salary', 'mortgage'],
    );
  });

  test('transfers count as neither income nor expense', () {
    expect(names(const TransactionFilter(types: {TransactionType.income})),
        ['salary']);
    expect(names(const TransactionFilter(types: {TransactionType.expense})),
        ['lunch', 'latte']);
    expect(names(const TransactionFilter(types: {TransactionType.transfer})),
        ['card payment', 'mortgage']);
  });

  test('combines different filters and widens within one', () {
    expect(
      names(const TransactionFilter(
        accountIds: {'checking'},
        types: {TransactionType.income, TransactionType.expense},
        categoryIds: {'food'},
      )),
      ['lunch'],
    );
  });

  test('leaves out split parents, like the web app', () {
    final split = [_transaction('parent', splitParent: true), ...all];
    const byType = TransactionFilter(types: {TransactionType.expense});
    expect(byType.apply(split, categories: []).map((t) => t.name),
        ['lunch', 'latte']);
  });

  test('toggling adds, then removes', () {
    final on = const TransactionFilter().toggleAccount('card');
    expect(on.accountIds, {'card'});
    expect(on.toggleAccount('card').isEmpty, isTrue);
  });
}
