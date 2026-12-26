import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/account.dart';
import '../models/offline_transaction.dart';
import '../models/transaction_filter.dart';
import '../providers/transactions_provider.dart';
import '../providers/accounts_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/categories_provider.dart';
import '../providers/privacy_provider.dart';
import '../utils/date_grouping.dart';
import '../theme/sure_spacing.dart';
import '../widgets/sure_button.dart';
import '../widgets/sure_chip.dart';
import '../widgets/transaction_day_header.dart';
import '../widgets/transaction_filter_sheet.dart';
import '../widgets/transaction_list_tile.dart';
import '../l10n/app_localizations.dart';
import 'transaction_edit_screen.dart';

class RecentTransactionsScreen extends StatefulWidget {
  const RecentTransactionsScreen({super.key, this.clock});

  /// Source of "today" for the day headers; injectable for tests.
  final DateTime Function()? clock;

  @override
  State<RecentTransactionsScreen> createState() =>
      _RecentTransactionsScreenState();
}

class _RecentTransactionsScreenState extends State<RecentTransactionsScreen> {
  final _scrollController = ScrollController();
  TransactionFilter _filter = const TransactionFilter();

  /// Whether the first load finished. Later loads keep the list on screen, so
  /// it stays where the user scrolled.
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadInitialData());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _setFilter(TransactionFilter filter) {
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    setState(() => _filter = filter);
  }

  void _openFilters() {
    showTransactionFilterSheet(
      context,
      filter: _filter,
      onChanged: _setFilter,
    );
  }

  /// Gets the access token once for both loads: the server rotates refresh
  /// tokens, so two parallel refreshes of an expired token would make the
  /// second one fail and log the user out.
  Future<void> _loadInitialData() async {
    final transactionsProvider = context.read<TransactionsProvider>();
    final categoriesProvider = context.read<CategoriesProvider>();
    final accessToken =
        await context.read<AuthProvider>().getValidAccessToken();
    if (accessToken == null) return;

    await Future.wait([
      transactionsProvider
          .fetchTransactions(accessToken: accessToken)
          .whenComplete(() => _loaded = true),
      categoriesProvider.fetchCategories(accessToken: accessToken),
    ]);
  }

  // The provider reloads the list this screen shows after a save, so there
  // is nothing to refresh when the editor closes.
  void _editTransaction(OfflineTransaction transaction) {
    Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => TransactionEditScreen(transaction: transaction),
      ),
    );
  }

  Future<void> _refreshTransactions() async {
    final authProvider = context.read<AuthProvider>();
    final transactionsProvider = context.read<TransactionsProvider>();

    final accessToken = await authProvider.getValidAccessToken();

    if (accessToken != null) {
      await transactionsProvider.fetchTransactions(
        accessToken: accessToken,
        forceSync: true,
      );
    }
  }

  Account? _getAccount(String accountId) {
    final accountsProvider = context.read<AccountsProvider>();
    try {
      return accountsProvider.accounts.firstWhere(
        (a) => a.id == accountId,
      );
    } catch (e) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final transactionsProvider = context.watch<TransactionsProvider>();
    final hideAmounts = context.watch<PrivacyProvider>().hidden;
    // Watched so rows show current category names once categories load.
    final categories = context.watch<CategoriesProvider>().categories;

    final transactions = _filter.apply(
      transactionsProvider.offlineTransactions,
      categories: categories,
    );
    // One flat list of headers and rows, so only visible ones are built.
    final entries = <Object>[
      for (final group in groupByDay(transactions, dateOf: (t) => t.date)) ...[
        TransactionDayHeader(group.day, clock: widget.clock),
        ...group.items,
      ],
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(l.recentTransactionsTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            tooltip: l.transactionsFilterTitle,
            onPressed: _openFilters,
          ),
        ],
      ),
      body: Column(
        children: [
          if (!_filter.isEmpty) _buildActiveFilters(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refreshTransactions,
              child: transactionsProvider.isLoading && !_loaded
                  ? const Center(child: CircularProgressIndicator())
                  : entries.isEmpty
                      ? _buildEmptyState(colorScheme)
                      : _buildList(entries, hideAmounts),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(List<Object> entries, bool hideAmounts) {
    final l = AppLocalizations.of(context);
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(
        SureSpacing.xl,
        SureSpacing.md,
        SureSpacing.xl,
        SureSpacing.xl,
      ),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        if (entry is! OfflineTransaction) return entry as Widget;
        final account = _getAccount(entry.accountId);
        return TransactionListTile(
          transaction: entry,
          flipSign: account?.isAsset == true || account?.isLiability == true,
          hideAmounts: hideAmounts,
          categoryLabel: context
              .read<CategoriesProvider>()
              .displayNameFor(entry.categoryId, entry.categoryName),
          accountName: account?.name ?? l.recentTransactionsUnknownAccount,
          isSplitParent: entry.splitParent == true,
          onEdit: () => _editTransaction(entry),
        );
      },
    );
  }

  /// One chip per active filter value; tapping a chip removes it.
  Widget _buildActiveFilters() {
    final options = transactionFilterOptions(context, _filter);
    return SizedBox(
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: SureSpacing.xl,
          vertical: SureSpacing.xs,
        ),
        child: Row(
          spacing: SureSpacing.md,
          children: [
            for (final option in [
              ...options.types,
              ...options.accounts,
              ...options.categories,
            ])
              if (option.selected)
                SureChip(
                  label: option.label,
                  selected: true,
                  onSelected: (_) => _setFilter(option.toggle(_filter)),
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(ColorScheme colorScheme) {
    final l = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 64,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              _filter.isEmpty
                  ? l.recentTransactionsEmpty
                  : l.transactionsFilterNoMatches,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            if (_filter.isEmpty)
              Text(
                l.recentTransactionsPullToRefresh,
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              )
            else
              SureButton(
                label: l.transactionsFilterClearAll,
                variant: SureButtonVariant.outline,
                onPressed: () => _setFilter(const TransactionFilter()),
              ),
          ],
        ),
      ),
    );
  }
}
