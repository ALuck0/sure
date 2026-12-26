import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sure_mobile/l10n/app_localizations.dart';
import 'package:sure_mobile/models/account.dart';
import 'package:sure_mobile/models/category.dart' as models;
import 'package:sure_mobile/models/offline_transaction.dart';
import 'package:sure_mobile/providers/accounts_provider.dart';
import 'package:sure_mobile/providers/auth_provider.dart';
import 'package:sure_mobile/providers/categories_provider.dart';
import 'package:sure_mobile/providers/privacy_provider.dart';
import 'package:sure_mobile/providers/transactions_provider.dart';
import 'package:sure_mobile/screens/recent_transactions_screen.dart';
import 'package:sure_mobile/services/offline_storage_service.dart';
import 'package:sure_mobile/services/sync_service.dart';
import 'package:sure_mobile/theme/sure_theme.dart';
import 'package:sure_mobile/widgets/sure_chip.dart';

class _FakeStorage implements OfflineStorageService {
  _FakeStorage(this.transactions);

  final List<OfflineTransaction> transactions;

  @override
  Future<List<OfflineTransaction>> getTransactions({String? accountId}) async =>
      transactions;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSync implements SyncService {
  /// Holds the sync open until completed.
  final gate = Completer<void>();

  @override
  Future<SyncResult> syncFromServer({
    required String accessToken,
    String? accountId,
  }) async {
    await gate.future;
    return SyncResult(success: true, syncedCount: 0);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuth extends ChangeNotifier implements AuthProvider {
  @override
  Future<String?> getValidAccessToken() async => 'token';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAccounts extends ChangeNotifier implements AccountsProvider {
  @override
  List<Account> get accounts => [
        for (final name in ['Checking', 'Savings'])
          Account(
            id: name,
            name: name,
            balance: '0',
            currency: 'USD',
            classification: 'asset',
            accountType: 'depository',
          ),
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCategories extends CategoriesProvider {
  @override
  List<models.Category> categories = [models.Category(id: 'food', name: 'Food')];

  void load(List<models.Category> loaded) {
    categories = loaded;
    notifyListeners();
  }

  @override
  Future<void> fetchCategories({required String accessToken}) async {}
}

OfflineTransaction _transaction(
  String name,
  String date, {
  String account = 'Checking',
  String? category,
}) =>
    OfflineTransaction(
      id: name,
      localId: 'local_$name',
      accountId: account,
      name: name,
      date: date,
      amount: r'$1.00',
      currency: 'USD',
      nature: 'expense',
      categoryId: category,
      syncStatus: SyncStatus.synced,
    );

void main() {
  late _FakeSync sync;

  Widget harness(
    List<OfflineTransaction> transactions, {
    DateTime? now,
    Locale locale = const Locale('en'),
  }) {
    sync = _FakeSync();
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(create: (_) => _FakeAuth()),
        ChangeNotifierProvider<AccountsProvider>(
          create: (_) => _FakeAccounts(),
        ),
        ChangeNotifierProvider<CategoriesProvider>(
          create: (_) => _FakeCategories(),
        ),
        ChangeNotifierProvider(
          create: (_) => PrivacyProvider(initialHidden: false),
        ),
        ChangeNotifierProvider(
          create: (_) => TransactionsProvider(
            offlineStorage: _FakeStorage(transactions),
            syncService: sync,
          ),
        ),
      ],
      child: MaterialApp(
        theme: SureTheme.light,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: RecentTransactionsScreen(
          clock: () => now ?? DateTime(2026, 12, 25, 9),
        ),
      ),
    );
  }

  testWidgets('groups transactions under date headers', (tester) async {
    // Tall enough to build every row at once.
    await tester.binding.setSurfaceSize(const Size(400, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(harness([
      _transaction('Coffee', '2026-12-25'),
      _transaction('Groceries', '2026-12-24'),
      _transaction('Fuel', '2026-12-22'),
      _transaction('Books', '2026-12-22'),
      _transaction('Gift', '2025-12-22'),
    ]));
    await tester.pumpAndSettle();

    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    final order = [
      'TODAY',
      'Coffee',
      'YESTERDAY',
      'Groceries',
      'DEC 22',
      'Fuel',
      'Books',
      'DEC 22, 2025',
      'Gift',
    ];
    expect(order.map(top), orderedEquals(order.map(top).toList()..sort()));
  });

  testWidgets('recognizes yesterday across a year boundary', (tester) async {
    await tester.pumpWidget(harness(
      [_transaction('Party', '2026-12-31')],
      now: DateTime(2027, 1, 1, 0, 5),
    ));
    await tester.pumpAndSettle();

    expect(find.text('YESTERDAY'), findsOneWidget);
  });

  testWidgets('localizes the headers', (tester) async {
    await tester.pumpWidget(harness(
      [
        _transaction('Coffee', '2026-12-25'),
        _transaction('Fuel', '2026-12-22'),
      ],
      locale: const Locale('fr'),
    ));
    await tester.pumpAndSettle();

    expect(find.text("AUJOURD'HUI"), findsOneWidget);
    expect(find.text('22 DÉC.'), findsOneWidget);
  });

  testWidgets('scrolls through everything',
      (tester) async {
    await tester.pumpWidget(harness([
      for (var i = 0; i < 150; i++) _transaction('Row $i', '2026-12-20'),
    ]));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Row 149'), 600);
    expect(find.text('Row 149'), findsOneWidget);
  });

  testWidgets('keeps the scroll position when transactions reload',
      (tester) async {
    await tester.pumpWidget(harness([
      for (var i = 0; i < 150; i++) _transaction('Row $i', '2026-12-20'),
    ]));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Row 100'), 600);
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(find.text('Row 100')).dy;

    final context = tester.element(find.byType(RecentTransactionsScreen));
    final reload = context
        .read<TransactionsProvider>()
        .fetchTransactions(accessToken: 'token', forceSync: true);
    await tester.pump();
    expect(find.text('Row 100'), findsOneWidget);

    sync.gate.complete();
    await reload;
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.text('Row 100')).dy, before);
  });

  Finder inSheet(String text) => find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(text),
      );

  testWidgets('filters from the sheet and clears from a chip', (tester) async {
    await tester.pumpWidget(harness([
      _transaction('Lunch', '2026-12-25', category: 'food'),
      _transaction('Rent', '2026-12-24'),
      _transaction('Snack', '2026-12-22', account: 'Savings', category: 'food'),
    ]));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Filter transactions'));
    await tester.pumpAndSettle();
    await tester.tap(inSheet('Food'));
    await tester.tap(inSheet('Savings'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.text('Snack'), findsOneWidget);
    expect(find.text('Lunch'), findsNothing);
    expect(find.text('TODAY'), findsNothing);

    await tester.tap(find.widgetWithText(SureChip, 'Savings'));
    await tester.pumpAndSettle();
    expect(find.text('Lunch'), findsOneWidget);
    expect(find.text('Rent'), findsNothing);
  });

  testWidgets('shows categories that load while the sheet is open',
      (tester) async {
    await tester.pumpWidget(harness([_transaction('Rent', '2026-12-24')]));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Filter transactions'));
    await tester.pumpAndSettle();
    expect(inSheet('Travel'), findsNothing);

    final context = tester.element(find.byType(RecentTransactionsScreen));
    (context.read<CategoriesProvider>() as _FakeCategories)
        .load([models.Category(id: 'travel', name: 'Travel')]);
    await tester.pumpAndSettle();
    expect(inSheet('Travel'), findsOneWidget);
  });

  testWidgets('offers to clear filters that match nothing', (tester) async {
    await tester.pumpWidget(harness([_transaction('Rent', '2026-12-24')]));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Filter transactions'));
    await tester.pumpAndSettle();
    await tester.tap(inSheet('Income'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('No transactions match these filters'), findsOneWidget);

    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();
    expect(find.text('Rent'), findsOneWidget);
  });
}
