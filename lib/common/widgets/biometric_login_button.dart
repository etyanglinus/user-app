import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fasta_deliveries/helper/biometric_login_helper.dart';

/// "Sign in with fingerprint / Face ID" under the password form. Shown only when biometric sign-in
/// is on for this device. A tap runs the biometric check and hands the unlocked details to
/// [onCredentials], which signs in through the normal login.
class BiometricLoginButton extends StatefulWidget {
  final Future<void> Function(BiometricCredentials credentials) onCredentials;
  const BiometricLoginButton({super.key, required this.onCredentials});

  @override
  State<BiometricLoginButton> createState() => _BiometricLoginButtonState();
}

class _BiometricLoginButtonState extends State<BiometricLoginButton> {
  bool _visible = false;
  bool _face = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final bool on = await BiometricLoginHelper.isEnabled() && await BiometricLoginHelper.isAvailable();
    final bool face = on && await BiometricLoginHelper.usesFace();
    if (mounted) setState(() { _visible = on; _face = face; });
  }

  Future<void> _signIn() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final BiometricCredentials? credentials = await BiometricLoginHelper.unlock();
      if (credentials != null) await widget.onCredentials(credentials);
    } finally {
      if (mounted) setState(() => _busy = false);
      _check();
    }
  }

  Future<void> _turnOff() async {
    await BiometricLoginHelper.disable();
    _check();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    final Color primary = Theme.of(context).primaryColor;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _busy ? null : _signIn,
            icon: _busy
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : Icon(_face ? Icons.face : Icons.fingerprint, color: primary),
            label: Text(_face ? 'sign_in_with_face_id'.tr : 'sign_in_with_fingerprint'.tr, style: TextStyle(color: primary)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: BorderSide(color: primary),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
        TextButton(onPressed: _busy ? null : _turnOff, child: Text('turn_off_biometric_sign_in'.tr, style: Theme.of(context).textTheme.bodySmall)),
      ]),
    );
  }
}
