import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LockService {
  static const String _keyPinEnabled = 'lock_pin_enabled';
  static const String _keyPinHash = 'lock_pin_hash';
  static const String _keyBioEnabled = 'lock_bio_enabled';

  final LocalAuthentication _localAuth = LocalAuthentication();

  Future<bool> isLockEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyPinEnabled) ?? false;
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
    await prefs.setBool(_keyBioEnabled, false);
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
      return supported && canCheck;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateBiometric() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'Xác thực để mở khóa Sổ Thu Chi',
      );
    } catch (_) {
      return false;
    }
  }

  String _hashPin(String pin) {
    final bytes = utf8.encode('so_thu_chi_salt_$pin');
    return sha256.convert(bytes).toString();
  }
}
