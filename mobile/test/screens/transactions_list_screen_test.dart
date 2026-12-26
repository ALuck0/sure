import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sure_mobile/l10n/app_localizations.dart';
import 'package:sure_mobile/models/account.dart';
import 'package:sure_mobile/models/category.dart' as models;
import 'package:sure_mobile/models/offline_transaction.dart';
import 'package:sure_mobile/providers/auth_provider.dart';
import 'package:sure_mobile/providers/categories_provider.dart';
import 'package:sure_mobile/providers/privacy_provider.dart';
import 'package:sure_mobile/providers/transaction_splits_provider.dart';
import 'package:sure_mobile/providers/transactions_provider.dart';
import 'package:sure_mobile/screens/transactions_list_screen.dart';
import 'package:sure_mobile/theme/sure_theme.dart';

class _FakeAuth extends ChangeNotifier implements AuthProvider {
  @override
  Future<String?> getValidAccessToken() async => 'token';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCategories extends CategoriesProvider {
  @override
  List<models.Category> get categories => const [];

  @override
  bool get isLoading => false;

  @override
  Future<void> fetchCategories({required String accessToken}) async {}
}

class _FakeTransactions extends ChangeNotifier implements TransactionsProvider {
  _FakeTransactions(this.offlineTransactions);

  @override
  final List<OfflineTransaction> offlineTransactions;

  @override
  bool get isLoading => false;

  @override
  String? get error => null;

  @override
  Future<void> fetchTransactions({
    required String accessToken,
    String? accountId,
    bool forceSync = false,
  }) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Knows one split: "Parent" with the child "Child".
class _FakeSplits extends ChangeNotifier implements TransactionSplitsProvider {
  @override
  bool isSplitParent(String transactionId) => transactionId == 'Parent';

  @override
  bool isSplitStatusKnown(String transactionId) => true;

  @override
  List<String>? childIdsFor(String parentId) =>
      parentId == 'Parent' ? ['Child'] : null;

  @override
  String? parentIdFor(String childId) => childId == 'Child' ? 'Parent' : null;

  @override
  Future<void> loadFlaggedParents({
    required String accessToken,
    required Iterable<String> transactionIds,
    int limit = 0,
  }) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

OfflineTransaction _transaction(String name, String date) => OfflineTransaction(
      id: name,
      localId: 'local_$name',
      accountId: 'acct',
      name: name,
      date: date,
      amount: r'$1.00',
      currency: 'USD',
      nature: 'expense',
      syncStatus: SyncStatus.synced,
    );

void main() {
  testWidgets('groups an account by day and keeps splits together',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(create: (_) => _FakeAuth()),
        ChangeNotifierProvider<CategoriesProvider>(
          create: (_) => _FakeCategories(),
        ),
        ChangeNotifierProvider<TransactionSplitsProvider>(
          create: (_) => _FakeSplits(),
        ),
        ChangeNotifierProvider(
          create: (_) => PrivacyProvider(initialHidden: false),
        ),
        ChangeNotifierProvider<TransactionsProvider>(
          create: (_) => _FakeTransactions([
            _transaction('Newest', '2020-03-05'),
            _transaction('Parent', '2020-03-04'),
            _transaction('Oldest', '2020-03-02'),
            _transaction('Child', '2020-03-01'),
          ]),
        ),
      ],
      child: MaterialApp(
        theme: SureTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: TransactionsListScreen(
          account: Account(
            id: 'acct',
            name: 'Checking',
            balance: '0',
            currency: 'USD',
            classification: 'asset',
            accountType: 'depository',
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    final order = [
      'MAR 5, 2020',
      'Newest',
      'MAR 4, 2020',
      'Parent',
      'Child',
      'MAR 2, 2020',
      'Oldest',
    ];
    expect(order.map(top), orderedEquals(order.map(top).toList()..sort()));
    expect(find.text('MAR 1, 2020'), findsNothing);
  });
}
