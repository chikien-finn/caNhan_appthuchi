import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/math/money_math.dart';
import '../../core/math/thousand_separator_formatter.dart';
import '../../core/providers/app_providers.dart';
import '../../data/models/category_model.dart';
import '../../data/models/salary_model.dart';
import '../../data/models/transaction_model.dart';
import '../../styles/index.dart';
import 'salary_calculator.dart';
import 'salary_guide_screen.dart';

class SalaryScreen extends ConsumerStatefulWidget {
  const SalaryScreen({super.key});

  @override
  ConsumerState<SalaryScreen> createState() => _SalaryScreenState();
}

class _SalaryScreenState extends ConsumerState<SalaryScreen> {
  SalaryMode _mode = SalaryMode.monthly;

  // Chế độ 1: Lương tháng
  final _baseSalaryCtrl = TextEditingController(text: '15,000,000');
  final _stdDaysCtrl = TextEditingController(text: '26');
  final _actualDaysCtrl = TextEditingController(text: '26');
  final _hoursPerDayCtrl = TextEditingController(text: '8');
  final _otNormalCtrl = TextEditingController(text: '0');
  final _otWeekendCtrl = TextEditingController(text: '0');
  final _otHolidayCtrl = TextEditingController(text: '0');

  // Chế độ 2: Theo giờ / ca / sản phẩm
  final _unitPriceCtrl = TextEditingController(text: '100,000');
  final _quantityCtrl = TextEditingController(text: '160');
  final _otQtyCtrl = TextEditingController(text: '0');
  final _otMultiCtrl = TextEditingController(text: '1.5');

  // Chế độ 3: Net -> Gross
  final _targetNetCtrl = TextEditingController(text: '20,000,000');

  // Chung: Phụ cấp, Thưởng, Phạt, Tạm ứng
  final _allowanceCtrl = TextEditingController(text: '0');
  final _bonusCtrl = TextEditingController(text: '0');
  final _penaltyCtrl = TextEditingController(text: '0');
  final _advanceCtrl = TextEditingController(text: '0');

  // Bảo hiểm & Thuế
  bool _applyInsurance = true;
  final _insBaseCtrl = TextEditingController(text: '');
  final _bhxhCtrl = TextEditingController(text: '8');
  final _bhytCtrl = TextEditingController(text: '1.5');
  final _bhtnCtrl = TextEditingController(text: '1');

  bool _applyTax = true;
  bool _exemptOtTax = true;
  final _personalDedCtrl = TextEditingController(text: '11,000,000');
  final _depDedCtrl = TextEditingController(text: '4,400,000');
  final _depCountCtrl = TextEditingController(text: '0');

  SalaryBreakdown? _result;
  List<SalaryRecordModel> _history = [];

  @override
  void initState() {
    super.initState();
    _calculate();
    _loadHistory();
  }

  @override
  void dispose() {
    for (final c in [
      _baseSalaryCtrl,
      _stdDaysCtrl,
      _actualDaysCtrl,
      _hoursPerDayCtrl,
      _otNormalCtrl,
      _otWeekendCtrl,
      _otHolidayCtrl,
      _unitPriceCtrl,
      _quantityCtrl,
      _otQtyCtrl,
      _otMultiCtrl,
      _targetNetCtrl,
      _allowanceCtrl,
      _bonusCtrl,
      _penaltyCtrl,
      _advanceCtrl,
      _insBaseCtrl,
      _bhxhCtrl,
      _bhytCtrl,
      _bhtnCtrl,
      _personalDedCtrl,
      _depDedCtrl,
      _depCountCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final list = await ref.read(salaryRepoProvider).getAll();
    if (mounted) setState(() => _history = list);
  }

  void _calculate() {
    final allowance = MoneyMath.parseOrZero(_allowanceCtrl.text);
    final bonus = MoneyMath.parseOrZero(_bonusCtrl.text);
    final penalty = MoneyMath.parseOrZero(_penaltyCtrl.text);
    final advance = MoneyMath.parseOrZero(_advanceCtrl.text);
    final insBase = MoneyMath.parseOrZero(_insBaseCtrl.text);
    final bhxh = MoneyMath.parseOrZero(_bhxhCtrl.text);
    final bhyt = MoneyMath.parseOrZero(_bhytCtrl.text);
    final bhtn = MoneyMath.parseOrZero(_bhtnCtrl.text);
    final personalDed = MoneyMath.parseOrZero(_personalDedCtrl.text);
    final depDed = MoneyMath.parseOrZero(_depDedCtrl.text);
    final depCount = int.tryParse(_depCountCtrl.text.trim()) ?? 0;

    late SalaryBreakdown res;
    switch (_mode) {
      case SalaryMode.monthly:
        res = SalaryCalculator.calculateMonthly(
          baseSalary: MoneyMath.parseOrZero(_baseSalaryCtrl.text),
          standardDays: MoneyMath.parseOrZero(_stdDaysCtrl.text),
          actualDays: MoneyMath.parseOrZero(_actualDaysCtrl.text),
          hoursPerDay: MoneyMath.parseOrZero(_hoursPerDayCtrl.text),
          otNormalHours: MoneyMath.parseOrZero(_otNormalCtrl.text),
          otWeekendHours: MoneyMath.parseOrZero(_otWeekendCtrl.text),
          otHolidayHours: MoneyMath.parseOrZero(_otHolidayCtrl.text),
          otNormalRate: Decimal.parse('1.5'),
          otWeekendRate: Decimal.parse('2'),
          otHolidayRate: Decimal.parse('3'),
          allowance: allowance,
          bonus: bonus,
          penalty: penalty,
          advance: advance,
          applyInsurance: _applyInsurance,
          insuranceBaseSalary: insBase,
          bhxhPercent: bhxh,
          bhytPercent: bhyt,
          bhtnPercent: bhtn,
          applyTax: _applyTax,
          exemptOvertimeTax: _exemptOtTax,
          personalDeduction: personalDed,
          dependentDeduction: depDed,
          dependentsCount: depCount,
        );
        break;
      case SalaryMode.hourly:
        res = SalaryCalculator.calculateByUnit(
          unitPrice: MoneyMath.parseOrZero(_unitPriceCtrl.text),
          quantity: MoneyMath.parseOrZero(_quantityCtrl.text),
          otQuantity: MoneyMath.parseOrZero(_otQtyCtrl.text),
          otMultiplier: MoneyMath.parseOrZero(_otMultiCtrl.text),
          allowance: allowance,
          bonus: bonus,
          penalty: penalty,
          advance: advance,
          applyInsurance: _applyInsurance,
          insuranceBaseSalary: insBase,
          bhxhPercent: bhxh,
          bhytPercent: bhyt,
          bhtnPercent: bhtn,
          applyTax: _applyTax,
          exemptOvertimeTax: _exemptOtTax,
          personalDeduction: personalDed,
          dependentDeduction: depDed,
          dependentsCount: depCount,
        );
        break;
      case SalaryMode.netToGross:
        res = SalaryCalculator.calculateNetToGross(
          targetNet: MoneyMath.parseOrZero(_targetNetCtrl.text),
          applyInsurance: _applyInsurance,
          customInsuranceBase: insBase > Decimal.zero ? insBase : null,
          bhxhPercent: bhxh,
          bhytPercent: bhyt,
          bhtnPercent: bhtn,
          applyTax: _applyTax,
          personalDeduction: personalDed,
          dependentDeduction: depDed,
          dependentsCount: depCount,
        );
        break;
    }

    setState(() => _result = res);
  }

  Future<void> _saveRecord({required bool alsoCreateIncomeTx}) async {
    final res = _result;
    if (res == null) return;

    final now = DateTime.now();
    final periodKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';

    int? linkedTxId;
    if (alsoCreateIncomeTx && res.finalTakeHome > Decimal.zero) {
      final incomeCats = await ref
          .read(categoryRepoProvider)
          .getAll(type: TransactionType.income);
      if (incomeCats.isNotEmpty) {
        final salaryCat = incomeCats.firstWhere(
          (c) => c.name.toLowerCase().contains('lương'),
          orElse: () => incomeCats.first,
        );
        linkedTxId = await ref.read(transactionRepoProvider).insert(
              TransactionModel(
                type: TransactionType.income,
                categoryId: salaryCat.id!,
                amount: res.finalTakeHome,
                currencyCode: 'VND',
                exchangeRate: Decimal.one,
                baseAmount: res.finalTakeHome,
                note: 'Chốt lương kỳ $periodKey (${_mode.label})',
                txDate: now,
                createdAt: now,
              ),
            );
        ref.read(dataVersionProvider.notifier).state++;
      }
    }

    await ref.read(salaryRepoProvider).insert(
          SalaryRecordModel(
            title: 'Bảng lương $periodKey',
            mode: _mode,
            periodKey: periodKey,
            grossAmount: res.grossIncome,
            insuranceTotal: res.insuranceTotal,
            taxAmount: res.taxAmount,
            netAmount: res.finalTakeHome,
            detailsJson: jsonEncode({
              'regularPay': res.regularPay.toString(),
              'otPay': res.otPay.toString(),
              'allowance': res.allowance.toString(),
              'bonus': res.bonus.toString(),
              'penalty': res.penalty.toString(),
              'advance': res.advanceAmount.toString(),
            }),
            linkedTxId: linkedTxId,
            createdAt: now,
          ),
        );

    await _loadHistory();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          alsoCreateIncomeTx
              ? 'Đã lưu bảng lương & ghi nhận Thu nhập vào Sổ Thu Chi'
              : 'Đã lưu bảng lương vào lịch sử',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final res = _result;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tính lương & Thuế'),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SalaryGuideScreen()),
              );
            },
            icon: const Icon(Icons.help_outline),
            label: const Text('Hướng dẫn'),
          ),
        ],
      ),
      body: ListView(
        padding: CommonStyle.screenPadding,
        children: [
          DropdownButtonFormField<SalaryMode>(
            initialValue: _mode,
            decoration: const InputDecoration(labelText: 'Chế độ tính lương'),
            items: SalaryMode.values
                .map(
                  (m) => DropdownMenuItem(value: m, child: Text(m.label)),
                )
                .toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() => _mode = val);
                _calculate();
              }
            },
          ),
          const SizedBox(height: CommonStyle.gapMd),
          if (_mode == SalaryMode.monthly) _buildMonthlyInputs(),
          if (_mode == SalaryMode.hourly) _buildHourlyInputs(),
          if (_mode == SalaryMode.netToGross) _buildNetToGrossInputs(),
          if (_mode != SalaryMode.netToGross) ...[
            const SizedBox(height: CommonStyle.gapMd),
            _buildAdjustmentInputs(),
          ],
          const SizedBox(height: CommonStyle.gapMd),
          _buildTaxAndInsuranceInputs(),
          const SizedBox(height: CommonStyle.gapLg),
          if (res != null) _buildResultCard(res),
          const SizedBox(height: CommonStyle.gapLg),
          if (_history.isNotEmpty) ...[
            const Text('Lịch sử bảng lương đã lưu', style: CommonStyle.sectionTitle),
            const SizedBox(height: CommonStyle.gapSm),
            ..._history.map(
              (item) => Card(
                margin: const EdgeInsets.only(bottom: CommonStyle.gapXs),
                child: ListTile(
                  title: Text('${item.title} (${item.mode.label})'),
                  subtitle: Text(
                    'Gross: ${MoneyMath.formatDecimal(item.grossAmount, symbol: '₫')} • Thuế: ${MoneyMath.formatDecimal(item.taxAmount, symbol: '₫')}',
                  ),
                  trailing: Text(
                    MoneyMath.formatDecimal(item.netAmount, symbol: '₫'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.income,
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildMonthlyInputs() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(CommonStyle.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Lương & Ngày công', style: CommonStyle.sectionTitle),
            const SizedBox(height: CommonStyle.gapSm),
            _numField(
              _baseSalaryCtrl,
              'Lương cơ bản / thỏa thuận (VND)',
              helper: 'Mức lương tháng theo hợp đồng trước khi cộng OT/phụ cấp',
            ),
            const SizedBox(height: CommonStyle.gapMd),
            _numField(
              _stdDaysCtrl,
              'Số ngày công chuẩn trong tháng',
              helper: 'Số ngày làm việc quy định (thường là 26 ngày)',
            ),
            const SizedBox(height: CommonStyle.gapMd),
            _numField(
              _actualDaysCtrl,
              'Số ngày công đi làm thực tế',
              helper: 'Có thể nhập số lẻ, ví dụ: 24.5 ngày',
            ),
            const SizedBox(height: CommonStyle.gapMd),
            _numField(
              _hoursPerDayCtrl,
              'Số giờ làm 1 ngày',
              helper: 'Thường là 8 giờ, dùng để chia ra đơn giá 1 giờ tăng ca',
            ),
            const SizedBox(height: CommonStyle.gapMd),
            _numField(
              _otNormalCtrl,
              'Giờ tăng ca ngày thường (hệ số 1.5x)',
              helper: 'Nhân 150% lương giờ',
            ),
            const SizedBox(height: CommonStyle.gapMd),
            _numField(
              _otWeekendCtrl,
              'Giờ tăng ca Thứ 7 / Chủ nhật (hệ số 2.0x)',
              helper: 'Nhân 200% lương giờ',
            ),
            const SizedBox(height: CommonStyle.gapMd),
            _numField(
              _otHolidayCtrl,
              'Giờ tăng ca ngày Lễ / Tết (hệ số 3.0x)',
              helper: 'Nhân 300% lương giờ',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHourlyInputs() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(CommonStyle.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tính theo giờ / ca / sản phẩm',
              style: CommonStyle.sectionTitle,
            ),
            const SizedBox(height: CommonStyle.gapSm),
            _numField(
              _unitPriceCtrl,
              'Đơn giá mỗi giờ / ca / sản phẩm (VND)',
            ),
            const SizedBox(height: CommonStyle.gapMd),
            _numField(
              _quantityCtrl,
              'Số lượng giờ / ca / sản phẩm làm được',
            ),
            const SizedBox(height: CommonStyle.gapMd),
            _numField(
              _otQtyCtrl,
              'Số lượng làm thêm (tăng ca)',
            ),
            const SizedBox(height: CommonStyle.gapMd),
            _numField(
              _otMultiCtrl,
              'Hệ số nhân tăng ca (vd: 1.5)',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNetToGrossInputs() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(CommonStyle.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Lương Net mong muốn', style: CommonStyle.sectionTitle),
            const SizedBox(height: CommonStyle.gapSm),
            _numField(
              _targetNetCtrl,
              'Thu nhập thực nhận Net (VND)',
              helper: 'App sẽ tính ngược ra mức Gross công ty cần trả cho bạn',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdjustmentInputs() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(CommonStyle.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Phụ cấp, Thưởng, Phạt & Tạm ứng',
              style: CommonStyle.sectionTitle,
            ),
            const SizedBox(height: CommonStyle.gapSm),
            _numField(_allowanceCtrl, 'Phụ cấp (ăn trưa, xăng xe, điện thoại...)'),
            const SizedBox(height: CommonStyle.gapMd),
            _numField(_bonusCtrl, 'Tiền thưởng / Hoa hồng'),
            const SizedBox(height: CommonStyle.gapMd),
            _numField(_penaltyCtrl, 'Tiền phạt / Khấu trừ khác'),
            const SizedBox(height: CommonStyle.gapMd),
            _numField(
              _advanceCtrl,
              'Đã tạm ứng trước trong tháng',
              helper: 'Khoản này sẽ trừ vào số tiền thực lĩnh cuối kỳ',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaxAndInsuranceInputs() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(CommonStyle.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Trừ Bảo hiểm (BHXH / BHYT / BHTN)'),
              value: _applyInsurance,
              onChanged: (v) {
                setState(() => _applyInsurance = v);
                _calculate();
              },
            ),
            if (_applyInsurance) ...[
              _numField(
                _insBaseCtrl,
                'Lương đóng bảo hiểm (VND)',
                helper: 'Bỏ trống = tính theo lương chính; nếu đóng mức khác thì nhập vào đây',
              ),
              const SizedBox(height: CommonStyle.gapMd),
              Row(
                children: [
                  Expanded(child: _numField(_bhxhCtrl, 'BHXH (%)')),
                  const SizedBox(width: CommonStyle.gapSm),
                  Expanded(child: _numField(_bhytCtrl, 'BHYT (%)')),
                ],
              ),
              const SizedBox(height: CommonStyle.gapMd),
              _numField(_bhtnCtrl, 'Bảo hiểm thất nghiệp - BHTN (%)'),
            ],
            const Divider(height: 24),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tính Thuế TNCN lũy tiến 7 bậc'),
              value: _applyTax,
              onChanged: (v) {
                setState(() => _applyTax = v);
                _calculate();
              },
            ),
            if (_applyTax) ...[
              if (_mode != SalaryMode.netToGross)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Miễn thuế phần chênh OT (theo luật VN)'),
                  value: _exemptOtTax,
                  onChanged: (v) {
                    setState(() => _exemptOtTax = v ?? true);
                    _calculate();
                  },
                ),
              const SizedBox(height: CommonStyle.gapSm),
              _numField(
                _personalDedCtrl,
                'Giảm trừ bản thân (VND)',
                helper: 'Phần thu nhập miễn thuế mặc định cho bản thân (11,000,000₫)',
              ),
              const SizedBox(height: CommonStyle.gapMd),
              _numField(
                _depDedCtrl,
                'Giảm trừ mỗi người phụ thuộc (VND)',
                helper: 'Mỗi con nhỏ / cha mẹ đã đăng ký được trừ thêm (4,400,000₫)',
              ),
              const SizedBox(height: CommonStyle.gapMd),
              _numField(
                _depCountCtrl,
                'Số người phụ thuộc',
                helper: 'Nhập số người (vd: 0, 1, 2...)',
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(SalaryBreakdown res) {
    return Container(
      padding: const EdgeInsets.all(CommonStyle.cardPadding),
      decoration: SalaryStyle.highlightBox(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _mode == SalaryMode.netToGross
                ? 'Lương Gross cần thiết'
                : 'Thực lĩnh về ví (Final Net)',
            style: CommonStyle.subtleCaption,
          ),
          const SizedBox(height: 4),
          Text(
            MoneyMath.formatDecimal(
              _mode == SalaryMode.netToGross
                  ? res.grossIncome
                  : res.finalTakeHome,
              symbol: '₫',
            ),
            style: SalaryStyle.resultBigAmount,
          ),
          const Divider(height: 20),
          _row('Lương chính theo công/đơn giá', res.regularPay),
          if (res.otPay > Decimal.zero) _row('Tổng tiền tăng ca (OT)', res.otPay),
          if (res.allowance > Decimal.zero) _row('Phụ cấp', res.allowance),
          if (res.bonus > Decimal.zero) _row('Thưởng', res.bonus),
          if (res.penalty > Decimal.zero) _row('Phạt / Trừ khác', -res.penalty),
          const Divider(height: 16),
          _row('Tổng Gross', res.grossIncome, bold: true),
          _row('BHXH + BHYT + BHTN', -res.insuranceTotal),
          if (res.otTaxExemptPart > Decimal.zero)
            _row('Phần OT được miễn thuế', res.otTaxExemptPart),
          _row('Thu nhập tính thuế', res.taxableIncome),
          _row('Thuế TNCN', -res.taxAmount),
          _row('Lương Net (sau BH & Thuế)', res.netIncome, bold: true),
          if (res.advanceAmount > Decimal.zero)
            _row('Trừ tạm ứng', -res.advanceAmount),
          const SizedBox(height: CommonStyle.gapMd),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _saveRecord(alsoCreateIncomeTx: false),
                  icon: const Icon(Icons.bookmark_add_outlined),
                  label: const Text('Lưu lịch sử'),
                ),
              ),
              const SizedBox(width: CommonStyle.gapSm),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _saveRecord(alsoCreateIncomeTx: true),
                  icon: const Icon(Icons.account_balance_wallet),
                  label: const Text('Ghi vào Thu nhập'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(String label, Decimal val, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: bold
                  ? SalaryStyle.breakdownLabel
                      .copyWith(fontWeight: FontWeight.w700)
                  : SalaryStyle.breakdownLabel,
            ),
          ),
          Text(
            MoneyMath.formatDecimal(val, symbol: '₫'),
            style: bold
                ? SalaryStyle.breakdownValue
                    .copyWith(fontWeight: FontWeight.w800)
                : SalaryStyle.breakdownValue,
          ),
        ],
      ),
    );
  }

  Widget _numField(
    TextEditingController ctrl,
    String label, {
    String? helper,
  }) {
    return TextField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [ThousandSeparatorInputFormatter()],
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        helperMaxLines: 2,
      ),
      onChanged: (_) => _calculate(),
    );
  }
}
