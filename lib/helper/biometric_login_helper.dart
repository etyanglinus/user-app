import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:local_auth/local_auth.dart';

/// Sign in with fingerprint or Face ID.
///
/// After a successful password sign-in the person is offered biometric sign-in once per account.
/// If they accept, the sign-in details are kept encrypted with platform keystore keys (Android Keystore,
/// iOS Keychain) — never in plain SharedPreferences and never on the
/// server. Later, a biometric check unlocks them and the app signs in through the normal login
/// endpoint, so the backend needs no change and every server-side rule (rate limits, suspended
/// accounts, password changes) still applies. A failed sign-in with stored details (password
/// changed) turns the feature off so the person signs in with their password again.
class BiometricLoginHelper {
  BiometricLoginHelper._();

  static const String _credentialKey = 'fasta_biometric_credentials';
  static const String _declinedKey = 'fasta_biometric_declined';

  static final LocalAuthentication _auth = LocalAuthentication();
  // flutter_secure_storage 10 encrypts with keys held in the Android Keystore by default.
  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
  );

  /// The device has a fingerprint or face enrolled and the app can use it.
  static Future<bool> isAvailable() async {
    if (kIsWeb) return false;
    try {
      final bool supported = await _auth.isDeviceSupported();
      final bool canCheck = await _auth.canCheckBiometrics;
      if (!supported || !canCheck) return false;
      final List<BiometricType> enrolled = await _auth.getAvailableBiometrics();
      return enrolled.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> usesFace() async {
    try {
      return (await _auth.getAvailableBiometrics()).contains(BiometricType.face);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isEnabled() async {
    if (kIsWeb) return false;
    try {
      return (await _storage.read(key: _credentialKey)) != null;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(biometricOnly: true, stickyAuth: true),
      );
    } catch (_) {
      return false;
    }
  }

  /// The stored details after a successful biometric check, or null.
  static Future<BiometricCredentials?> unlock() async {
    if (!await isEnabled()) return null;
    if (!await authenticate('biometric_unlock_reason'.tr)) return null;
    try {
      final String? raw = await _storage.read(key: _credentialKey);
      if (raw == null) return null;
      return BiometricCredentials.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      await disable();
      return null;
    }
  }

  static Future<void> enable(BiometricCredentials credentials) async {
    await _storage.write(key: _credentialKey, value: jsonEncode(credentials.toJson()));
    await _storage.delete(key: _declinedKey);
  }

  static Future<void> disable() async {
    try {
      await _storage.delete(key: _credentialKey);
    } catch (_) {}
  }

  /// After a password sign-in: offer biometric sign-in once per account, or refresh the stored
  /// password when the feature is already on for this account.
  static Future<void> offerAfterLogin(BiometricCredentials credentials) async {
    if (!await isAvailable()) return;
    try {
      final String? raw = await _storage.read(key: _credentialKey);
      if (raw != null) {
        final BiometricCredentials saved = BiometricCredentials.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        if (saved.identifier == credentials.identifier) {
          await enable(credentials);
          return;
        }
      }
      if ((await _storage.read(key: _declinedKey)) == credentials.identifier) return;
    } catch (_) {
      return;
    }

    final bool face = await usesFace();
    final BuildContext? context = Get.context;
    if (context == null || !context.mounted) return;
    final bool? accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(face ? Icons.face : Icons.fingerprint, size: 40, color: Theme.of(dialogContext).primaryColor),
        title: Text(face ? 'biometric_offer_title_face'.tr : 'biometric_offer_title'.tr),
        content: Text('biometric_offer_body'.tr),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text('not_now'.tr)),
          ElevatedButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: Text('turn_on'.tr)),
        ],
      ),
    );

    if (accepted == true) {
      // Confirm it is really the owner before storing the details.
      if (await authenticate('biometric_enable_reason'.tr)) {
        await enable(credentials);
      }
    } else if (accepted == false) {
      await _storage.write(key: _declinedKey, value: credentials.identifier);
    }
  }
}

class BiometricCredentials {
  final String identifier;
  final String password;
  final String fieldType;
  final String countryDialCode;

  const BiometricCredentials({required this.identifier, required this.password, this.fieldType = '', this.countryDialCode = ''});

  factory BiometricCredentials.fromJson(Map<String, dynamic> json) => BiometricCredentials(
        identifier: json['identifier'] as String,
        password: json['password'] as String,
        fieldType: (json['field_type'] as String?) ?? '',
        countryDialCode: (json['country_dial_code'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {
        'identifier': identifier,
        'password': password,
        'field_type': fieldType,
        'country_dial_code': countryDialCode,
      };
}
