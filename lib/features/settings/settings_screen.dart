import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/math/money_math.dart';
import '../../core/math/thousand_separator_formatter.dart';
import '../../core/providers/app_providers.dart';
import '../../core/update/update_dialog.dart';
import '../../core/update/update_service.dart';
import '../../data/models/category_model.dart';
import '../../data/models/currency_model.dart';
import '../../styles/index.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  List<CurrencyModel> _currencies = [];
  List<CategoryModel> _categories = [];
  bool _pinEnabled = false;
  bool _bioEnabled = false;
  bool _canUseBio = false;
  bool _checkingUpdate = false;
  String _appVersion = '';
  bool _hasGeminiKey = false;
  String _geminiKeyPreview = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final lock = ref.read(lockServiceProvider);
    final results = await Future.wait([
      ref.read(currencyRepoProvider).getAll(),
      ref.read(categoryRepoProvider).getAll(),
      lock.isPinEnabled(),
      lock.isBiometricEnabled(),
      lock.canUseBiometrics(),
      UpdateService.checkForUpdate(),
      ref.read(bankScanServiceProvider).getApiKey(),
    ]);
    if (!mounted) return;
    final updateInfo = results[5] as UpdateCheckResult;
    final geminiKey = results[6] as String;
    setState(() {
      _currencies = results[0] as List<CurrencyModel>;
      _categories = results[1] as List<CategoryModel>;
      _pinEnabled = results[2] as bool;
      _bioEnabled = results[3] as bool;
      _canUseBio = results[4] as bool;
      _appVersion =
          'v${updateInfo.currentVersion} (build ${updateInfo.currentBuildNumber})';
      _hasGeminiKey = geminiKey.isNotEmpty;
      _geminiKeyPreview = geminiKey.length > 8
          ? '${geminiKey.substring(0, 4)}...${geminiKey.substring(geminiKey.length - 4)}'
          : (geminiKey.isNotEmpty ? '••••' : '');
    });
  }

  Future<void> _addOrEditCurrency([CurrencyModel? existing]) async {
    final codeCtrl = TextEditingController(text: existing?.code ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final symbolCtrl = TextEditingController(text: existing?.symbol ?? '');
    final rateCtrl = TextEditingController(
      text: existing != null
          ? ThousandSeparatorInputFormatter.formatRawString(
              existing.rateToBase.toString(),
            )
          : '',
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Thêm tiền tệ' : 'Sửa tỷ giá ${existing.code}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: codeCtrl,
              enabled: existing == null,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Mã tiền tệ (vd: SGD, KRW)',
              ),
            ),
            const SizedBox(height: CommonStyle.gapSm),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Tên tiền tệ'),
            ),
            const SizedBox(height: CommonStyle.gapSm),
            TextField(
              controller: symbolCtrl,
              decoration: const InputDecoration(labelText: 'Ký hiệu (vd: S\$, ₩)'),
            ),
            const SizedBox(height: CommonStyle.gapSm),
            TextField(
              controller: rateCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [ThousandSeparatorInputFormatter()],
              decoration: const InputDecoration(
                labelText: 'Tỷ giá quy đổi về VND',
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
      ),
    );

    if (ok != true) return;
    final code = codeCtrl.text.trim().toUpperCase();
    final rate = MoneyMath.tryParse(rateCtrl.text);
    if (code.isEmpty || rate == null || rate <= Decimal.zero) return;

    await ref.read(currencyRepoProvider).upsert(
          CurrencyModel(
            code: code,
            name: nameCtrl.text.trim().isEmpty ? code : nameCtrl.text.trim(),
            symbol:
                symbolCtrl.text.trim().isEmpty ? code : symbolCtrl.text.trim(),
            rateToBase: rate,
            isDefault: existing?.isDefault ?? false,
          ),
        );
    _load();
  }

  Future<void> _addCategory() async {
    final nameCtrl = TextEditingController();
    TransactionType type = TransactionType.expense;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Thêm danh mục mới'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<TransactionType>(
                initialValue: type,
                decoration: const InputDecoration(labelText: 'Loại'),
                items: TransactionType.values
                    .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDlg(() => type = v);
                },
              ),
              const SizedBox(height: CommonStyle.gapSm),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Tên danh mục'),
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
              child: const Text('Thêm'),
            ),
          ],
        ),
      ),
    );

    if (ok != true) return;
    final name = nameCtrl.text.trim();
    if (name.isEmpty) return;

    await ref.read(categoryRepoProvider).insert(
          CategoryModel(
            name: name,
            type: type,
            iconCode: Icons.label_outline.codePoint,
            colorValue: type == TransactionType.income ? 0xFF16A34A : 0xFF0F766E,
          ),
        );
    ref.read(dataVersionProvider.notifier).state++;
    _load();
  }

  Future<void> _setupPin() async {
    final pinCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đặt mã PIN 4 số'),
        content: TextField(
          controller: pinCtrl,
          keyboardType: TextInputType.number,
          maxLength: 4,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Nhập 4 chữ số'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );

    if (ok != true) return;
    final pin = pinCtrl.text.trim();
    if (pin.length != 4 || int.tryParse(pin) == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PIN phải gồm đúng 4 chữ số')),
        );
      }
      return;
    }

    await ref.read(lockServiceProvider).setPin(pin);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt')),
      body: ListView(
        padding: CommonStyle.screenPadding,
        children: [
          const Text('Giao diện', style: CommonStyle.sectionTitle),
          const SizedBox(height: CommonStyle.gapXs),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(CommonStyle.cardPadding),
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text('Sáng'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text('Tối'),
                  ),
                ],
                selected: {
                  themeMode == ThemeMode.light ? ThemeMode.light : ThemeMode.dark,
                },
                onSelectionChanged: (set) {
                  ref.read(themeModeProvider.notifier).setMode(set.first);
                },
              ),
            ),
          ),
          const SizedBox(height: CommonStyle.gapLg),
          const Text('Bảo mật ứng dụng', style: CommonStyle.sectionTitle),
          const SizedBox(height: CommonStyle.gapXs),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Khóa ứng dụng bằng PIN 4 số'),
                  value: _pinEnabled,
                  onChanged: (v) async {
                    if (v) {
                      await _setupPin();
                    } else {
                      await ref.read(lockServiceProvider).disablePin();
                      _load();
                    }
                  },
                ),
                if (_canUseBio)
                  SwitchListTile(
                    title: const Text('Mở khóa bằng Vân tay / Sinh trắc học'),
                    subtitle: const Text('Có thể bật riêng mà không cần mã PIN'),
                    value: _bioEnabled,
                    onChanged: (v) => _toggleBiometric(v),
                  ),
              ],
            ),
          ),
          const SizedBox(height: CommonStyle.gapLg),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Tiền tệ & Tỷ giá', style: CommonStyle.sectionTitle),
              TextButton.icon(
                onPressed: () => _addOrEditCurrency(),
                icon: const Icon(Icons.add),
                label: const Text('Thêm'),
              ),
            ],
          ),
          if (_currencies.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(CommonStyle.cardPadding),
                child: Builder(
                  builder: (context) {
                    final defaultCur = _currencies.firstWhere(
                      (c) => c.isDefault,
                      orElse: () => _currencies.first,
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: defaultCur.code,
                          decoration: const InputDecoration(
                            labelText: 'Tiền tệ mặc định',
                          ),
                          items: _currencies
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c.code,
                                  child: Text('${c.code} - ${c.name} (${c.symbol})'),
                                ),
                              )
                              .toList(),
                          onChanged: (code) async {
                            if (code == null || code == defaultCur.code) return;
                            await ref
                                .read(currencyRepoProvider)
                                .setDefault(code);
                            ref.read(dataVersionProvider.notifier).state++;
                            _load();
                          },
                        ),
                        if (defaultCur.code != 'VND') ...[
                          const SizedBox(height: CommonStyle.gapSm),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Tỷ giá: 1 ${defaultCur.code} = ${MoneyMath.formatDecimal(defaultCur.rateToBase, symbol: '₫')}',
                                style: CommonStyle.subtleCaption,
                              ),
                              TextButton.icon(
                                onPressed: () => _addOrEditCurrency(defaultCur),
                                icon: const Icon(Icons.edit_outlined, size: 16),
                                label: const Text('Sửa tỷ giá'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ),
          const SizedBox(height: CommonStyle.gapLg),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Danh mục Thu / Chi', style: CommonStyle.sectionTitle),
              TextButton.icon(
                onPressed: _addCategory,
                icon: const Icon(Icons.add),
                label: const Text('Thêm'),
              ),
            ],
          ),
          Card(
            child: ExpansionTile(
              title: Text('Quản lý danh mục (${_categories.length})'),
              children: _categories.map((cat) {
                return ListTile(
                  leading: Icon(
                    IconData(cat.iconCode, fontFamily: 'MaterialIcons'),
                    color: Color(cat.colorValue),
                  ),
                  title: Text(cat.name),
                  subtitle: Text(cat.type.label),
                  trailing: cat.isSystem
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            if (cat.id != null) {
                              await ref
                                  .read(categoryRepoProvider)
                                  .delete(cat.id!);
                              ref.read(dataVersionProvider.notifier).state++;
                              _load();
                            }
                          },
                        ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: CommonStyle.gapLg),
          const Text('Quét ảnh chuyển khoản (AI)', style: CommonStyle.sectionTitle),
          const SizedBox(height: CommonStyle.gapXs),
          Card(
            child: ListTile(
              leading: const Icon(Icons.auto_awesome_outlined),
              title: const Text('Gemini API Key'),
              subtitle: Text(
                _hasGeminiKey
                    ? 'Đã cấu hình ($_geminiKeyPreview)'
                    : 'Chưa cấu hình — lấy miễn phí tại aistudio.google.com',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: _editGeminiApiKey,
            ),
          ),
          const SizedBox(height: CommonStyle.gapLg),
          const Text('Cập nhật', style: CommonStyle.sectionTitle),
          const SizedBox(height: CommonStyle.gapXs),
          Card(
            child: ListTile(
              leading: const Icon(Icons.system_update_outlined),
              title: const Text('Kiểm tra cập nhật'),
              trailing: _checkingUpdate
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_appVersion.isNotEmpty)
                          Text(
                            _appVersion,
                            style: CommonStyle.subtleCaption,
                          ),
                        const SizedBox(width: 4),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
              onTap: _checkingUpdate ? null : _handleCheckUpdate,
            ),
          ),
          const SizedBox(height: 36),
        ],
      ),
    );
  }

  Future<void> _toggleBiometric(bool enable) async {
    final lock = ref.read(lockServiceProvider);
    if (!enable) {
      await lock.setBiometricEnabled(false);
      await _load();
      return;
    }
    final res = await lock.authenticateBiometricWithResult();
    if (!mounted) return;
    if (res.success) {
      await lock.setBiometricEnabled(true);
      await _load();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res.error ?? 'Chưa xác thực được sinh trắc học, không thể bật',
          ),
        ),
      );
    }
  }

  Future<void> _handleCheckUpdate() async {
    setState(() => _checkingUpdate = true);
    final res = await UpdateService.checkForUpdate();
    if (!mounted) return;
    setState(() => _checkingUpdate = false);

    if (res.availableUpdate != null) {
      await UpdateDialog.show(
        context,
        info: res.availableUpdate!,
        currentVersion: res.currentVersion,
      );
    } else if (res.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.errorMessage!)),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bạn đang dùng phiên bản mới nhất'),
        ),
      );
    }
  }

  Future<void> _editGeminiApiKey() async {
    final current = await ref.read(bankScanServiceProvider).getApiKey();
    if (!mounted) return;
    final ctrl = TextEditingController(text: current);
    bool obscure = true;

    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Cấu hình Gemini API Key'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tạo key miễn phí tại aistudio.google.com/apikey. Key chỉ lưu trên máy và chỉ dùng để đọc ảnh giao dịch, không liên kết tài khoản ngân hàng.',
                style: CommonStyle.subtleCaption,
              ),
              const SizedBox(height: CommonStyle.gapSm),
              TextField(
                controller: ctrl,
                obscureText: obscure,
                decoration: InputDecoration(
                  labelText: 'AIza...',
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    ),
                    onPressed: () => setDlg(() => obscure = !obscure),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            if (current.isNotEmpty)
              TextButton(
                onPressed: () => Navigator.pop(ctx, ''),
                child: const Text('Xóa key'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );

    if (saved == null) return;
    await ref.read(bankScanServiceProvider).setApiKey(saved);
    if (!mounted) return;
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved.isEmpty ? 'Đã xóa Gemini API Key' : 'Đã lưu Gemini API Key',
        ),
      ),
    );
  }
}
