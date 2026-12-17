import 'dart:typed_data';

import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../core/math/money_math.dart';
import '../../core/math/thousand_separator_formatter.dart';
import '../../core/providers/app_providers.dart';
import '../../data/models/category_model.dart';
import '../../data/models/currency_model.dart';
import '../../data/models/transaction_model.dart';
import '../../styles/index.dart';
import 'bank_scan_service.dart';

class BankScanScreen extends ConsumerStatefulWidget {
  const BankScanScreen({super.key});

  @override
  ConsumerState<BankScanScreen> createState() => _BankScanScreenState();
}

class _BankScanScreenState extends ConsumerState<BankScanScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _apiKeyCtrl = TextEditingController();

  List<CategoryModel> _categories = [];
  Map<String, CurrencyModel> _currencyByCode = {};
  bool _hasApiKey = false;
  bool _loadingMeta = true;
  bool _scanning = false;
  bool _saving = false;
  String? _error;

  Uint8List? _imageBytes;
  List<ScannedTransactionDraft> _drafts = [];

  @override
  void initState() {
    super.initState();
    _loadMeta();
  }

  @override
  void dispose() {
    _apiKeyCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMeta() async {
    final results = await Future.wait([
      ref.read(categoryRepoProvider).getAll(),
      ref.read(currencyRepoProvider).getAll(),
      ref.read(bankScanServiceProvider).getApiKey(),
    ]);
    if (!mounted) return;
    final cats = results[0] as List<CategoryModel>;
    final curs = results[1] as List<CurrencyModel>;
    final key = results[2] as String;
    setState(() {
      _categories = cats;
      _currencyByCode = {for (final c in curs) c.code.toUpperCase(): c};
      _hasApiKey = key.isNotEmpty;
      _apiKeyCtrl.text = key;
      _loadingMeta = false;
    });
  }

  Future<void> _saveInlineApiKey() async {
    final trimmed = _apiKeyCtrl.text.trim();
    if (trimmed.isEmpty) return;
    await ref.read(bankScanServiceProvider).setApiKey(trimmed);
    if (!mounted) return;
    setState(() {
      _hasApiKey = true;
      _error = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã lưu Gemini API Key')),
    );
  }

  Future<void> _pickAndScan(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 90,
      maxWidth: 2048,
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    final mimeType = _guessMimeType(picked.name, picked.mimeType);

    setState(() {
      _imageBytes = bytes;
      _scanning = true;
      _error = null;
      _drafts = [];
    });

    try {
      final drafts = await ref
          .read(bankScanServiceProvider)
          .scanBankStatementImage(
            imageBytes: bytes,
            mimeType: mimeType,
            categories: _categories,
          );
      if (!mounted) return;
      setState(() {
        _drafts = drafts;
        _scanning = false;
      });
    } on BankScanException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _scanning = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Có lỗi khi đọc ảnh: $e';
        _scanning = false;
      });
    }
  }

  String _guessMimeType(String filename, String? explicitMime) {
    if (explicitMime != null && explicitMime.startsWith('image/')) {
      return explicitMime;
    }
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  void _toggleAll(bool selectAll) {
    setState(() {
      for (final d in _drafts) {
        d.selected = selectAll;
      }
    });
  }

  Future<void> _saveSelected() async {
    final selected = _drafts.where((d) => d.selected).toList();
    if (selected.isEmpty) return;

    setState(() => _saving = true);
    final repo = ref.read(transactionRepoProvider);
    final now = DateTime.now();

    for (final draft in selected) {
      final currency = _currencyByCode[draft.currencyCode.toUpperCase()];
      final rate = currency?.rateToBase ?? Decimal.one;
      final code = currency?.code ?? 'VND';
      final baseAmount = draft.amount * rate;

      await repo.insert(
        TransactionModel(
          type: draft.type,
          categoryId: draft.categoryId,
          amount: draft.amount,
          currencyCode: code,
          exchangeRate: rate,
          baseAmount: baseAmount,
          note: draft.note,
          txDate: draft.txDate,
          createdAt: now,
        ),
      );
    }

    ref.read(dataVersionProvider.notifier).state++;
    if (!mounted) return;
    Navigator.pop(context, true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Đã thêm ${selected.length} giao dịch từ ảnh!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedDrafts = _drafts.where((d) => d.selected).toList();
    var sumIncome = Decimal.zero;
    var sumExpense = Decimal.zero;
    for (final d in selectedDrafts) {
      final rate = _currencyByCode[d.currencyCode.toUpperCase()]?.rateToBase ??
          Decimal.one;
      final base = d.amount * rate;
      if (d.type == TransactionType.income) {
        sumIncome += base;
      } else {
        sumExpense += base;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quét ảnh chuyển khoản'),
        actions: [
          if (_drafts.isNotEmpty)
            TextButton(
              onPressed: () {
                final allSelected =
                    _drafts.every((element) => element.selected);
                _toggleAll(!allSelected);
              },
              child: Text(
                _drafts.every((d) => d.selected) ? 'Bỏ chọn' : 'Chọn hết',
              ),
            ),
        ],
      ),
      bottomNavigationBar: _drafts.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  onPressed:
                      _saving || selectedDrafts.isEmpty ? null : _saveSelected,
                  style: CommonStyle.primaryButtonStyle(context),
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline),
                  label: Text(
                    _saving
                        ? 'Đang lưu...'
                        : 'Lưu ${selectedDrafts.length} giao dịch đã chọn',
                  ),
                ),
              ),
            ),
      body: _loadingMeta
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: CommonStyle.screenPadding,
              children: [
                if (!_hasApiKey) _buildApiKeyCard(),
                _buildPickerSection(),
                if (_scanning) ...[
                  const SizedBox(height: CommonStyle.gapLg),
                  const Center(
                    child: Column(
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: CommonStyle.gapSm),
                        Text('AI đang đọc các giao dịch trong ảnh...'),
                      ],
                    ),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: CommonStyle.gapMd),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(CommonStyle.cardPadding),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: AppColors.expense,
                          ),
                          const SizedBox(width: CommonStyle.gapSm),
                          Expanded(child: Text(_error!)),
                        ],
                      ),
                    ),
                  ),
                ],
                if (_drafts.isNotEmpty) ...[
                  const SizedBox(height: CommonStyle.gapMd),
                  _buildSummaryStrip(
                    count: selectedDrafts.length,
                    income: sumIncome,
                    expense: sumExpense,
                  ),
                  const SizedBox(height: CommonStyle.gapSm),
                  for (var i = 0; i < _drafts.length; i++)
                    _buildDraftCard(_drafts[i], i),
                ],
              ],
            ),
    );
  }

  Widget _buildApiKeyCard() {
    return Card(
      margin: const EdgeInsets.only(bottom: CommonStyle.gapMd),
      child: Padding(
        padding: const EdgeInsets.all(CommonStyle.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Cần Gemini API Key (miễn phí)',
              style: CommonStyle.sectionTitle,
            ),
            const SizedBox(height: CommonStyle.gapXs),
            const Text(
              'Lấy key miễn phí tại aistudio.google.com/apikey. Key chỉ lưu trên máy để đọc ảnh giao dịch, không liên kết tài khoản ngân hàng.',
              style: CommonStyle.subtleCaption,
            ),
            const SizedBox(height: CommonStyle.gapSm),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _apiKeyCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Dán Gemini API Key (AIza...)',
                    ),
                  ),
                ),
                const SizedBox(width: CommonStyle.gapSm),
                FilledButton(
                  onPressed: _saveInlineApiKey,
                  child: const Text('Lưu'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPickerSection() {
    return Container(
      padding: const EdgeInsets.all(CommonStyle.cardPadding),
      decoration: HomeStyle.scanDropzoneDecoration(context),
      child: Column(
        children: [
          if (_imageBytes != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                _imageBytes!,
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: CommonStyle.gapSm),
          ] else ...[
            const Icon(
              Icons.document_scanner_outlined,
              size: 40,
              color: AppColors.primary,
            ),
            const SizedBox(height: CommonStyle.gapXs),
            const Text(
              'Chọn ảnh chụp lịch sử chuyển khoản',
              style: CommonStyle.sectionTitle,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            const Text(
              'Hỗ trợ nhiều giao dịch trong 1 ảnh (VCB, MB, TCB, Momo...)',
              style: CommonStyle.subtleCaption,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: CommonStyle.gapMd),
          ],
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _scanning
                      ? null
                      : () => _pickAndScan(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(
                    _imageBytes == null ? 'Chọn ảnh' : 'Chọn ảnh khác',
                  ),
                ),
              ),
              if (!kIsWeb) ...[
                const SizedBox(width: CommonStyle.gapSm),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _scanning
                        ? null
                        : () => _pickAndScan(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Chụp ảnh'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryStrip({
    required int count,
    required Decimal income,
    required Decimal expense,
  }) {
    return Container(
      padding: const EdgeInsets.all(CommonStyle.cardPadding),
      decoration: HomeStyle.summaryCardDecoration(context),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Đã chọn $count giao dịch', style: HomeStyle.summaryLabel),
                const SizedBox(height: 2),
                Text(
                  '+${MoneyMath.formatDecimal(income, symbol: '₫')}',
                  style: HomeStyle.summarySubAmount,
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text('Tổng Chi dự kiến', style: HomeStyle.summaryLabel),
                const SizedBox(height: 2),
                Text(
                  '-${MoneyMath.formatDecimal(expense, symbol: '₫')}',
                  style: HomeStyle.summarySubAmount,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDraftCard(ScannedTransactionDraft draft, int index) {
    final catsForType = _categories
        .where((c) => c.type == draft.type && c.id != null)
        .toList();
    final validCategoryId = catsForType.any((c) => c.id == draft.categoryId)
        ? draft.categoryId
        : (catsForType.isNotEmpty ? catsForType.first.id! : null);

    return Card(
      margin: const EdgeInsets.only(bottom: CommonStyle.gapSm),
      child: Padding(
        padding: const EdgeInsets.all(CommonStyle.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Checkbox(
                  value: draft.selected,
                  onChanged: (v) =>
                      setState(() => draft.selected = v ?? false),
                ),
                Expanded(
                  child: SegmentedButton<TransactionType>(
                    segments: const [
                      ButtonSegment(
                        value: TransactionType.expense,
                        label: Text('Chi tiêu'),
                      ),
                      ButtonSegment(
                        value: TransactionType.income,
                        label: Text('Thu nhập'),
                      ),
                    ],
                    selected: {draft.type},
                    onSelectionChanged: (set) {
                      final newType = set.first;
                      if (newType == draft.type) return;
                      final nextCats = _categories
                          .where((c) => c.type == newType && c.id != null)
                          .toList();
                      setState(() {
                        draft.type = newType;
                        if (nextCats.isNotEmpty) {
                          draft.categoryId = nextCats.first.id!;
                        }
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: CommonStyle.gapSm),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    key: ValueKey('amount_${index}_${draft.type.value}'),
                    initialValue: ThousandSeparatorInputFormatter.formatRawString(
                      draft.amount.toString(),
                    ),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [ThousandSeparatorInputFormatter()],
                    decoration: InputDecoration(
                      labelText: 'Số tiền (${draft.currencyCode})',
                    ),
                    onChanged: (val) {
                      final parsed = MoneyMath.tryParse(val);
                      if (parsed != null && parsed > Decimal.zero) {
                        draft.amount = parsed;
                      }
                    },
                  ),
                ),
                const SizedBox(width: CommonStyle.gapSm),
                Expanded(
                  flex: 3,
                  child: DropdownButtonFormField<int>(
                    key: ValueKey('cat_${index}_${draft.type.value}'),
                    initialValue: validCategoryId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Danh mục'),
                    items: catsForType
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(c.name, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => draft.categoryId = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: CommonStyle.gapSm),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: ValueKey('note_$index'),
                    initialValue: draft.note,
                    decoration: const InputDecoration(labelText: 'Ghi chú'),
                    onChanged: (v) => draft.note = v.trim(),
                  ),
                ),
                const SizedBox(width: CommonStyle.gapSm),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: draft.txDate,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked == null || !mounted) return;
                    setState(() {
                      draft.txDate = DateTime(
                        picked.year,
                        picked.month,
                        picked.day,
                        draft.txDate.hour,
                        draft.txDate.minute,
                      );
                    });
                  },
                  icon: const Icon(Icons.calendar_today_outlined, size: 16),
                  label: Text(DateFormat('dd/MM/yy').format(draft.txDate)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
