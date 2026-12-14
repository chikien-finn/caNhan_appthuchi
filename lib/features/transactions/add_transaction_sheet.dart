import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/math/money_math.dart';
import '../../core/math/thousand_separator_formatter.dart';
import '../../core/providers/app_providers.dart';
import '../../data/models/category_model.dart';
import '../../data/models/currency_model.dart';
import '../../data/models/transaction_model.dart';
import '../../styles/index.dart';

class AddTransactionSheet extends ConsumerStatefulWidget {
  final TransactionModel? existing;

  const AddTransactionSheet({super.key, this.existing});

  @override
  ConsumerState<AddTransactionSheet> createState() =>
      _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<AddTransactionSheet> {
  late TransactionType _type;
  final _amountCtrl = TextEditingController();
  final _rateCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  List<CategoryModel> _categories = [];
  List<CurrencyModel> _currencies = [];
  int? _selectedCategoryId;
  String _selectedCurrency = 'VND';
  DateTime _selectedDate = DateTime.now();
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _type = ex?.type ?? TransactionType.expense;
    if (ex != null) {
      _amountCtrl.text = ThousandSeparatorInputFormatter.formatRawString(
        ex.amount.toString(),
      );
      _rateCtrl.text = ThousandSeparatorInputFormatter.formatRawString(
        ex.exchangeRate.toString(),
      );
      _noteCtrl.text = ex.note;
      _selectedCategoryId = ex.categoryId;
      _selectedCurrency = ex.currencyCode;
      _selectedDate = ex.txDate;
    }
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    final cats = await ref.read(categoryRepoProvider).getAll();
    final curs = await ref.read(currencyRepoProvider).getAll();
    if (!mounted) return;
    setState(() {
      _categories = cats;
      _currencies = curs;
      _syncCategoryDefault();
      if (widget.existing == null && curs.isNotEmpty) {
        final cur = curs.firstWhere(
          (c) => c.code == _selectedCurrency,
          orElse: () => curs.first,
        );
        _selectedCurrency = cur.code;
        _rateCtrl.text = ThousandSeparatorInputFormatter.formatRawString(
          cur.rateToBase.toString(),
        );
      }
      _loading = false;
    });
  }

  void _syncCategoryDefault() {
    final matching = _categories.where((c) => c.type == _type).toList();
    if (matching.isEmpty) {
      _selectedCategoryId = null;
      return;
    }
    final exists = matching.any((c) => c.id == _selectedCategoryId);
    if (!exists) {
      _selectedCategoryId = matching.first.id;
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _rateCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Decimal? get _previewBaseAmount {
    final amt = MoneyMath.tryParse(_amountCtrl.text);
    final rate = MoneyMath.tryParse(_rateCtrl.text);
    if (amt == null || rate == null) return null;
    return amt * rate;
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDate),
    );
    if (!mounted) return;
    setState(() {
      _selectedDate = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? _selectedDate.hour,
        time?.minute ?? _selectedDate.minute,
      );
    });
  }

  Future<void> _save() async {
    final amount = MoneyMath.tryParse(_amountCtrl.text);
    final rate = MoneyMath.tryParse(_rateCtrl.text);
    if (amount == null || amount <= Decimal.zero) {
      _showSnack('Nhập số tiền hợp lệ lớn hơn 0');
      return;
    }
    if (rate == null || rate <= Decimal.zero) {
      _showSnack('Tỷ giá quy đổi phải lớn hơn 0');
      return;
    }
    if (_selectedCategoryId == null) {
      _showSnack('Chọn danh mục giao dịch');
      return;
    }

    setState(() => _saving = true);
    final baseAmount = amount * rate;
    final now = DateTime.now();

    final tx = TransactionModel(
      id: widget.existing?.id,
      type: _type,
      categoryId: _selectedCategoryId!,
      amount: amount,
      currencyCode: _selectedCurrency,
      exchangeRate: rate,
      baseAmount: baseAmount,
      note: _noteCtrl.text.trim(),
      txDate: _selectedDate,
      createdAt: widget.existing?.createdAt ?? now,
    );

    final repo = ref.read(transactionRepoProvider);
    if (widget.existing == null) {
      await repo.insert(tx);
    } else {
      await repo.update(tx);
    }

    ref.read(dataVersionProvider.notifier).state++;
    if (mounted) Navigator.of(context).pop(true);
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final filteredCats = _categories.where((c) => c.type == _type).toList();
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottomInset + 16),
      child: _loading
          ? const SizedBox(
              height: 220,
              child: Center(child: CircularProgressIndicator()),
            )
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.existing == null
                        ? 'Thêm giao dịch mới'
                        : 'Chỉnh sửa giao dịch',
                    style: CommonStyle.sectionTitle,
                  ),
                  const SizedBox(height: CommonStyle.gapMd),
                  SegmentedButton<TransactionType>(
                    segments: const [
                      ButtonSegment(
                        value: TransactionType.expense,
                        label: Text('Chi tiêu'),
                        icon: Icon(Icons.arrow_upward),
                      ),
                      ButtonSegment(
                        value: TransactionType.income,
                        label: Text('Thu nhập'),
                        icon: Icon(Icons.arrow_downward),
                      ),
                    ],
                    selected: {_type},
                    onSelectionChanged: (set) {
                      setState(() {
                        _type = set.first;
                        _syncCategoryDefault();
                      });
                    },
                  ),
                  const SizedBox(height: CommonStyle.gapMd),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: _amountCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [ThousandSeparatorInputFormatter()],
                          decoration: const InputDecoration(
                            labelText: 'Số tiền (giữ cả số lẻ)',
                            hintText: 'vd: 150,000.5',
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: CommonStyle.gapSm),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedCurrency,
                          decoration: const InputDecoration(labelText: 'Tiền'),
                          items: _currencies
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c.code,
                                  child: Text('${c.code} (${c.symbol})'),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val == null) return;
                            final cur = _currencies.firstWhere(
                              (c) => c.code == val,
                            );
                            setState(() {
                              _selectedCurrency = val;
                              _rateCtrl.text =
                                  ThousandSeparatorInputFormatter.formatRawString(
                                cur.rateToBase.toString(),
                              );
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  if (_selectedCurrency != 'VND') ...[
                    const SizedBox(height: CommonStyle.gapSm),
                    TextField(
                      controller: _rateCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [ThousandSeparatorInputFormatter()],
                      decoration: InputDecoration(
                        labelText: 'Tỷ giá 1 $_selectedCurrency → VND',
                        helperText: _previewBaseAmount != null
                            ? 'Quy đổi: ${MoneyMath.formatDecimal(_previewBaseAmount!, symbol: '₫')}'
                            : null,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ],
                  const SizedBox(height: CommonStyle.gapSm),
                  DropdownButtonFormField<int>(
                    initialValue: _selectedCategoryId,
                    decoration: const InputDecoration(labelText: 'Danh mục'),
                    items: filteredCats
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.id,
                            child: Row(
                              children: [
                                Icon(
                                  IconData(
                                    c.iconCode,
                                    fontFamily: 'MaterialIcons',
                                  ),
                                  size: 18,
                                  color: Color(c.colorValue),
                                ),
                                const SizedBox(width: 8),
                                Text(c.name),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) =>
                        setState(() => _selectedCategoryId = val),
                  ),
                  const SizedBox(height: CommonStyle.gapSm),
                  TextField(
                    controller: _noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Ghi chú (tìm kiếm nhanh bằng từ khóa)',
                      hintText: 'vd: Cà phê sáng, Tiền nhà tháng 12...',
                    ),
                  ),
                  const SizedBox(height: CommonStyle.gapSm),
                  OutlinedButton.icon(
                    onPressed: _pickDateTime,
                    icon: const Icon(Icons.calendar_today, size: 18),
                    label: Text(
                      DateFormat('dd/MM/yyyy HH:mm').format(_selectedDate),
                    ),
                  ),
                  const SizedBox(height: CommonStyle.gapMd),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    style: CommonStyle.primaryButtonStyle(context),
                    child: Text(_saving ? 'Đang lưu...' : 'Lưu giao dịch'),
                  ),
                ],
              ),
            ),
    );
  }
}
