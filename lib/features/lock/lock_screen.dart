import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../styles/index.dart';

class LockScreen extends ConsumerStatefulWidget {
  final VoidCallback onUnlocked;

  const LockScreen({super.key, required this.onUnlocked});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  String _pin = '';
  String? _error;
  bool _pinEnabled = true;
  bool _bioAvailable = false;

  @override
  void initState() {
    super.initState();
    _initLockOptions();
  }

  Future<void> _initLockOptions() async {
    final lock = ref.read(lockServiceProvider);
    final pinEnabled = await lock.isPinEnabled();
    final bioEnabled = await lock.isBiometricEnabled();
    final canBio = await lock.canUseBiometrics();
    if (!mounted) return;
    setState(() {
      _pinEnabled = pinEnabled;
      _bioAvailable = bioEnabled && canBio;
    });
    if (_bioAvailable) {
      final ok = await lock.authenticateBiometric();
      if (ok && mounted) {
        widget.onUnlocked();
      }
    } else if (!pinEnabled && mounted) {
      widget.onUnlocked();
    }
  }

  Future<void> _onDigit(String d) async {
    if (_pin.length >= 4) return;
    setState(() {
      _pin += d;
      _error = null;
    });

    if (_pin.length == 4) {
      final ok = await ref.read(lockServiceProvider).verifyPin(_pin);
      if (!mounted) return;
      if (ok) {
        widget.onUnlocked();
      } else {
        setState(() {
          _pin = '';
          _error = 'Mã PIN không đúng, thử lại nhé';
        });
      }
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: CommonStyle.screenPadding,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_outline, size: 52, color: AppColors.primary),
              const SizedBox(height: CommonStyle.gapMd),
              const Text('Mở khóa Sổ Thu Chi', style: LockStyle.title),
              const SizedBox(height: CommonStyle.gapXs),
              Text(
                _pinEnabled
                    ? 'Nhập mã PIN 4 số để tiếp tục'
                    : 'Xác thực vân tay hoặc mật khẩu thiết bị để tiếp tục',
                style: LockStyle.subtitle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: CommonStyle.gapLg),
              if (_pinEnabled) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (i) {
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      width: 16,
                      height: 16,
                      decoration: LockStyle.pinDotDecoration(
                        context,
                        i < _pin.length,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: CommonStyle.gapMd),
                SizedBox(
                  height: 22,
                  child: _error != null
                      ? Text(_error!, style: LockStyle.errorText)
                      : null,
                ),
                const SizedBox(height: CommonStyle.gapMd),
                _buildKeypad(),
              ],
              if (_bioAvailable) ...[
                const SizedBox(height: CommonStyle.gapMd),
                if (_pinEnabled)
                  TextButton.icon(
                    onPressed: () async {
                      final ok = await ref
                          .read(lockServiceProvider)
                          .authenticateBiometric();
                      if (ok && mounted) widget.onUnlocked();
                    },
                    icon: const Icon(Icons.fingerprint),
                    label: const Text('Dùng sinh trắc học'),
                  )
                else
                  FilledButton.icon(
                    onPressed: () async {
                      final ok = await ref
                          .read(lockServiceProvider)
                          .authenticateBiometric();
                      if (ok && mounted) widget.onUnlocked();
                    },
                    icon: const Icon(Icons.fingerprint),
                    label: const Text('Mở khóa bằng Sinh trắc học'),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKeypad() {
    final rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', 'del'],
    ];

    return Column(
      children: rows.map((row) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: row.map((key) {
            if (key.isEmpty) {
              return const SizedBox(width: 84, height: 68);
            }
            if (key == 'del') {
              return SizedBox(
                width: 84,
                height: 68,
                child: IconButton(
                  onPressed: _onBackspace,
                  icon: const Icon(Icons.backspace_outlined),
                ),
              );
            }
            return Padding(
              padding: const EdgeInsets.all(6),
              child: SizedBox(
                width: 72,
                height: 56,
                child: OutlinedButton(
                  onPressed: () => _onDigit(key),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    key,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      }).toList(),
    );
  }
}
