import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LockService {
  static const String _keyPinEnabled = 'lock_pin_enabled';
  static const String _keyPinHash = 'lock_pin_hash';
  static const String _keyBioEnabled = 'lock_bio_enabled';

  final LocalAuthentication _localAuth = LocalAuthentication();

  Future<bool> isPinEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyPinEnabled) ?? false;
  }

  Future<bool> isLockEnabled() async {
    final pin = await isPinEnabled();
    final bio = await isBiometricEnabled();
    return pin || bio;
  }

  Future<bool> isBiometricEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyBioEnabled) ?? false;
  }

  Future<void> setPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyPinHash, _hashPin(pin));
    await prefs.setBool(_keyPinEnabled, true);
  }

  Future<void> disablePin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyPinEnabled, false);
    await prefs.remove(_keyPinHash);
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyBioEnabled, enabled);
  }

  Future<bool> verifyPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_keyPinHash);
    if (saved == null) return false;
    return saved == _hashPin(pin);
  }

  Future<bool> canUseBiometrics() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      if (!supported || !canCheck) return false;
      final available = await _localAuth.getAvailableBiometrics();
      return available.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<({bool success, String? error})> authenticateBiometricWithResult() async {
    try {
      final ok = await _localAuth.authenticate(
        localizedReason: 'Xác thực để mở khóa Sổ Thu Chi',
        biometricOnly: false,
      );
      return (success: ok, error: null);
    } catch (e) {
      return (success: false, error: e.toString());
    }
  }

  Future<bool> authenticateBiometric() async {
    final res = await authenticateBiometricWithResult();
    return res.success;
  }

  String _hashPin(String pin) {
    final bytes = utf8.encode('so_thu_chi_salt_$pin');
    return sha256.convert(bytes).toString();
  }
}
