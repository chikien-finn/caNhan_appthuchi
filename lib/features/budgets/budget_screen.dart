import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/math/money_math.dart';
import '../../core/math/thousand_separator_formatter.dart';
import '../../core/providers/app_providers.dart';
import '../../data/models/budget_model.dart';
import '../../data/models/category_model.dart';
import '../../styles/index.dart';

class BudgetScreen extends ConsumerStatefulWidget {
  const BudgetScreen({super.key});

  @override
  ConsumerState<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends ConsumerState<BudgetScreen> {
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  List<BudgetStatusItem> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final items = await ref
        .read(budgetRepoProvider)
        .getMonthlyBudgetStatus(_selectedMonth);
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  Future<void> _openAddBudgetDialog([BudgetStatusItem? existing]) async {
    final cats = await ref
        .read(categoryRepoProvider)
        .getAll(type: TransactionType.expense);
    if (!mounted || cats.isEmpty) return;

    int selectedCatId = existing?.budget.categoryId ?? cats.first.id!;
    final limitCtrl = TextEditingController(
      text: existing != null
          ? ThousandSeparatorInputFormatter.formatRawString(
              existing.budget.limitAmount.toString(),
            )
          : '',
    );
    final warnCtrl = TextEditingController(
      text: (existing?.budget.warningPercent ?? 80).toString(),
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDlgState) {
            return AlertDialog(
              title: Text(
                existing == null
                    ? 'Đặt hạn mức chi tiêu'
                    : 'Cập nhật hạn mức',
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int>(
                    initialValue: selectedCatId,
                    decoration: const InputDecoration(labelText: 'Danh mục chi'),
                    items: cats
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(c.name),
                          ),
                        )
                        .toList(),
                    onChanged: existing != null
                        ? null
                        : (v) {
                            if (v != null) {
                              setDlgState(() => selectedCatId = v);
                            }
                          },
                  ),
                  const SizedBox(height: CommonStyle.gapSm),
                  TextField(
                    controller: limitCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [ThousandSeparatorInputFormatter()],
                    decoration: const InputDecoration(
                      labelText: 'Hạn mức tháng (VND)',
                      hintText: 'vd: 5,000,000',
                    ),
                  ),
                  const SizedBox(height: CommonStyle.gapSm),
                  TextField(
                    controller: warnCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Cảnh báo khi đạt (%)',
                      hintText: '80',
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Hủy'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Lưu'),
                ),
              ],
            );
          },
        );
      },
    );

    if (ok != true) return;
    final limit = MoneyMath.tryParse(limitCtrl.text);
    final warn = int.tryParse(warnCtrl.text.trim()) ?? 80;
    if (limit == null || limit <= Decimal.zero) return;

    final monthKey =
        '${_selectedMonth.year}-${_selectedMonth.month.toString().padLeft(2, '0')}';

    await ref.read(budgetRepoProvider).upsertBudget(
          BudgetModel(
            id: existing?.budget.id,
            categoryId: selectedCatId,
            monthKey: monthKey,
            limitAmount: limit,
            warningPercent: warn.clamp(1, 100),
          ),
        );
    _load();
  }

  Future<void> _deleteBudget(int id) async {
    await ref.read(budgetRepoProvider).deleteBudget(id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(dataVersionProvider, (_, _) {
      _load();
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ngân sách tháng'),
        actions: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () {
              setState(() {
                _selectedMonth = DateTime(
                  _selectedMonth.year,
                  _selectedMonth.month - 1,
                );
              });
              _load();
            },
          ),
          Center(
            child: Text(
              'Tháng ${_selectedMonth.month}/${_selectedMonth.year}',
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
              _load();
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddBudgetDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Đặt hạn mức'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const Center(
                  child: Padding(
                    padding: CommonStyle.screenPadding,
                    child: Text(
                      'Chưa có hạn mức nào cho tháng này.\nNhấn "Đặt hạn mức" để kiểm soát chi tiêu theo danh mục.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: CommonStyle.listPadding,
                  itemCount: _items.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: CommonStyle.gapSm),
                  itemBuilder: (context, index) {
                    final item = _items[index];
                    final statusColor = BudgetStyle.statusColor(
                      isExceeded: item.isExceeded,
                      isNearLimit: item.isNearLimit,
                    );
                    final percentText =
                        '${(item.progressRatio * 100).toStringAsFixed(1)}%';

                    return Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _openAddBudgetDialog(item),
                        child: Padding(
                          padding: const EdgeInsets.all(CommonStyle.cardPadding),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    IconData(
                                      item.categoryIconCode,
                                      fontFamily: 'MaterialIcons',
                                    ),
                                    color: Color(item.categoryColorValue),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      item.categoryName,
                                      style: CommonStyle.sectionTitle,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration:
                                        BudgetStyle.statusBadgeDecoration(
                                      statusColor,
                                    ),
                                    child: Text(
                                      item.isExceeded
                                          ? 'Vượt $percentText'
                                          : item.isNearLimit
                                              ? 'Sắp vượt ($percentText)'
                                              : percentText,
                                      style: BudgetStyle.percentBadgeText
                                          .copyWith(color: statusColor),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 20,
                                    ),
                                    onPressed: () {
                                      if (item.budget.id != null) {
                                        _deleteBudget(item.budget.id!);
                                      }
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: CommonStyle.gapSm),
                              LinearProgressIndicator(
                                value: item.progressRatio.clamp(0.0, 1.0),
                                color: statusColor,
                                minHeight: 8,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              const SizedBox(height: CommonStyle.gapSm),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Đã chi: ${MoneyMath.formatDecimal(item.spentAmount, symbol: '₫')}',
                                  ),
                                  Text(
                                    'Hạn mức: ${MoneyMath.formatDecimal(item.budget.limitAmount, symbol: '₫')}',
                                    style: CommonStyle.subtleCaption,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.isExceeded
                                    ? 'Vượt quá: ${MoneyMath.formatDecimal(item.remaining.abs(), symbol: '₫')}'
                                    : 'Còn lại: ${MoneyMath.formatDecimal(item.remaining, symbol: '₫')}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: statusColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
