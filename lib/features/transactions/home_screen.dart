import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/math/money_math.dart';
import '../../core/providers/app_providers.dart';
import '../../data/models/category_model.dart';
import '../../data/models/transaction_model.dart';
import '../../styles/index.dart';
import 'add_transaction_sheet.dart';
import 'bank_scan_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const int _pageSize = 30;

  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  Timer? _debounce;

  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  bool _filterAllTime = false;
  TransactionType? _filterType;
  int? _filterCategoryId;
  String? _filterCurrency;

  List<TransactionModel> _items = [];
  List<CategoryModel> _categories = [];
  TransactionSummary _summary = TransactionSummary(
    totalIncome: Decimal.zero,
    totalExpense: Decimal.zero,
    totalCount: 0,
  );

  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    _loadInitial();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  TransactionFilter _buildFilter() {
    DateTime? from;
    DateTime? to;
    if (!_filterAllTime) {
      from = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
      to = DateTime(
        _selectedMonth.year,
        _selectedMonth.month + 1,
        0,
        23,
        59,
        59,
        999,
      );
    }

    return TransactionFilter(
      keyword: _searchCtrl.text.trim(),
      type: _filterType,
      categoryId: _filterCategoryId,
      currencyCode: _filterCurrency,
      fromDate: from,
      toDate: to,
    );
  }

  Future<void> _loadInitial() async {
    setState(() => _loading = true);
    final filter = _buildFilter();
    final txRepo = ref.read(transactionRepoProvider);
    final catRepo = ref.read(categoryRepoProvider);

    final results = await Future.wait([
      txRepo.fetchPage(filter: filter, limit: _pageSize, offset: 0),
      txRepo.getSummary(filter),
      catRepo.getAll(),
    ]);

    if (!mounted) return;
    final page = results[0] as List<TransactionModel>;
    setState(() {
      _items = page;
      _summary = results[1] as TransactionSummary;
      _categories = results[2] as List<CategoryModel>;
      _hasMore = page.length == _pageSize;
      _loading = false;
    });
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    final page = await ref.read(transactionRepoProvider).fetchPage(
          filter: _buildFilter(),
          limit: _pageSize,
          offset: _items.length,
        );
    if (!mounted) return;
    setState(() {
      _items.addAll(page);
      _hasMore = page.length == _pageSize;
      _loadingMore = false;
    });
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 250) {
      _loadMore();
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), _loadInitial);
  }

  Future<void> _openEditor([TransactionModel? existing]) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AddTransactionSheet(existing: existing),
    );
    if (changed == true) {
      _loadInitial();
    }
  }

  Future<void> _openBankScan() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const BankScanScreen()),
    );
    if (changed == true) {
      _loadInitial();
    }
  }

  Future<void> _openFilterDialog() async {
    final cats = _categories;
    TransactionType? tmpType = _filterType;
    int? tmpCat = _filterCategoryId;
    bool tmpAllTime = _filterAllTime;

    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: CommonStyle.screenPadding,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Bộ lọc nâng cao', style: CommonStyle.sectionTitle),
                  const SizedBox(height: CommonStyle.gapSm),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Tìm kiếm toàn bộ thời gian'),
                    value: tmpAllTime,
                    onChanged: (v) => setSheetState(() => tmpAllTime = v),
                  ),
                  DropdownButtonFormField<TransactionType?>(
                    initialValue: tmpType,
                    decoration: const InputDecoration(labelText: 'Loại giao dịch'),
                    items: const [
                      DropdownMenuItem(value: null, child: Text('Tất cả')),
                      DropdownMenuItem(
                        value: TransactionType.income,
                        child: Text('Thu nhập'),
                      ),
                      DropdownMenuItem(
                        value: TransactionType.expense,
                        child: Text('Chi tiêu'),
                      ),
                    ],
                    onChanged: (v) => setSheetState(() => tmpType = v),
                  ),
                  const SizedBox(height: CommonStyle.gapSm),
                  DropdownButtonFormField<int?>(
                    initialValue: tmpCat,
                    decoration: const InputDecoration(labelText: 'Danh mục'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Tất cả')),
                      ...cats.map(
                        (c) => DropdownMenuItem(
                          value: c.id,
                          child: Text('${c.name} (${c.type.label})'),
                        ),
                      ),
                    ],
                    onChanged: (v) => setSheetState(() => tmpCat = v),
                  ),
                  const SizedBox(height: CommonStyle.gapMd),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            setState(() {
                              _filterType = null;
                              _filterCategoryId = null;
                              _filterCurrency = null;
                              _filterAllTime = false;
                            });
                            Navigator.pop(ctx);
                            _loadInitial();
                          },
                          child: const Text('Đặt lại'),
                        ),
                      ),
                      const SizedBox(width: CommonStyle.gapSm),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            setState(() {
                              _filterType = tmpType;
                              _filterCategoryId = tmpCat;
                              _filterAllTime = tmpAllTime;
                            });
                            Navigator.pop(ctx);
                            _loadInitial();
                          },
                          child: const Text('Áp dụng'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _deleteTx(TransactionModel tx) async {
    if (tx.id == null) return;
    await ref.read(transactionRepoProvider).delete(tx.id!);
    ref.read(dataVersionProvider.notifier).state++;
    _loadInitial();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(dataVersionProvider, (_, _) {
      _loadInitial();
    });

    final monthLabel = _filterAllTime
        ? 'Tất cả thời gian'
        : 'Tháng ${_selectedMonth.month}/${_selectedMonth.year}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sổ Thu Chi'),
        actions: [
          if (!_filterAllTime) ...[
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () {
                setState(() {
                  _selectedMonth = DateTime(
                    _selectedMonth.year,
                    _selectedMonth.month - 1,
                  );
                });
                _loadInitial();
              },
            ),
            Center(
              child: Text(
                monthLabel,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: () {
                setState(() {
                  _selectedMonth = DateTime(
                    _selectedMonth.year,
                    _selectedMonth.month + 1,
                  );
                });
                _loadInitial();
              },
            ),
          ] else
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: Chip(
                  label: const Text('Tất cả'),
                  onDeleted: () {
                    setState(() => _filterAllTime = false);
                    _loadInitial();
                  },
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.extended(
            heroTag: 'scan_fab',
            onPressed: _openBankScan,
            icon: const Icon(Icons.document_scanner_outlined),
            label: const Text('Quét ảnh'),
          ),
          const SizedBox(width: 10),
          FloatingActionButton.extended(
            heroTag: 'add_fab',
            onPressed: () => _openEditor(),
            icon: const Icon(Icons.add),
            label: const Text('Ghi chép'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: HomeStyle.summaryCardDecoration(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Số dư ròng (VND)', style: HomeStyle.summaryLabel),
                      Text(
                        '${_summary.totalCount} giao dịch',
                        style: HomeStyle.summaryLabel,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    MoneyMath.formatDecimal(_summary.netBalance, symbol: '₫'),
                    style: HomeStyle.summaryBalance,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Tổng Thu', style: HomeStyle.summaryLabel),
                            const SizedBox(height: 2),
                            Text(
                              '+${MoneyMath.formatDecimal(_summary.totalIncome, symbol: '₫')}',
                              style: HomeStyle.summarySubAmount,
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text('Tổng Chi', style: HomeStyle.summaryLabel),
                            const SizedBox(height: 2),
                            Text(
                              '-${MoneyMath.formatDecimal(_summary.totalExpense, symbol: '₫')}',
                              style: HomeStyle.summarySubAmount,
                              textAlign: TextAlign.right,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: _onSearchChanged,
                    decoration: InputDecoration(
                      hintText: 'Tìm ghi chú, danh mục, số tiền...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchCtrl.clear();
                                _loadInitial();
                              },
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: _openFilterDialog,
                  icon: Icon(
                    Icons.tune,
                    color: (_filterType != null ||
                            _filterCategoryId != null ||
                            _filterAllTime)
                        ? AppColors.primary
                        : null,
                  ),
                  tooltip: 'Lọc nâng cao',
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _items.isEmpty
                    ? const Center(
                        child: Text('Chưa có giao dịch nào khớp điều kiện'),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadInitial,
                        child: ListView.separated(
                          controller: _scrollCtrl,
                          padding: CommonStyle.listPadding,
                          itemCount: _items.length + (_loadingMore ? 1 : 0),
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: CommonStyle.gapXs),
                          itemBuilder: (context, index) {
                            if (index >= _items.length) {
                              return const Padding(
                                padding: EdgeInsets.all(16),
                                child: Center(child: CircularProgressIndicator()),
                              );
                            }
                            final tx = _items[index];
                            final isIncome =
                                tx.type == TransactionType.income;
                            final sign = isIncome ? '+' : '-';
                            final amountText = MoneyMath.formatDecimal(
                              tx.amount,
                              symbol: tx.currencyCode == 'VND'
                                  ? '₫'
                                  : tx.currencyCode,
                            );

                            return Dismissible(
                              key: ValueKey(tx.id ?? index),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                decoration: BoxDecoration(
                                  color: AppColors.expense,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.delete,
                                  color: Colors.white,
                                ),
                              ),
                              onDismissed: (_) => _deleteTx(tx),
                              child: Card(
                                child: ListTile(
                                  onTap: () => _openEditor(tx),
                                  leading: Container(
                                    width: 42,
                                    height: 42,
                                    decoration:
                                        HomeStyle.categoryIconDecoration(
                                      tx.categoryColorValue ?? 0xFF546E7A,
                                    ),
                                    child: Icon(
                                      IconData(
                                        tx.categoryIconCode ??
                                            Icons.receipt_long.codePoint,
                                        fontFamily: 'MaterialIcons',
                                      ),
                                      color: Color(
                                        tx.categoryColorValue ?? 0xFF546E7A,
                                      ),
                                    ),
                                  ),
                                  title: Text(
                                    tx.categoryName ?? 'Danh mục',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    [
                                      if (tx.note.isNotEmpty) tx.note,
                                      DateFormat('dd/MM/yyyy HH:mm')
                                          .format(tx.txDate),
                                    ].join(' • '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  trailing: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        '$sign$amountText',
                                        style:
                                            HomeStyle.txAmountStyle(isIncome),
                                      ),
                                      if (tx.currencyCode != 'VND')
                                        Text(
                                          '≈ ${MoneyMath.formatDecimal(tx.baseAmount, symbol: '₫')}',
                                          style: CommonStyle.subtleCaption,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
