import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../auth/biometric_auth_service.dart';
import '../providers/core_providers.dart';
import '../theme/fud_colors.dart';
import '../theme/fud_theme.dart';
import '../theme/fud_typography.dart';
import '../theme/fud_widgets.dart';

/// Shared Login PIN & Biometric (Fingerprint / Face ID) settings card for signed-in
/// Students and Bikers. Lets users create/change a 4-6 digit Login PIN and enable
/// hardware biometrics when supported by the device.
class FudSecurityLoginCard extends ConsumerStatefulWidget {
  const FudSecurityLoginCard({
    super.key,
    required this.hasPin,
    this.onPinSaved,
  });

  final bool hasPin;
  final VoidCallback? onPinSaved;

  @override
  ConsumerState<FudSecurityLoginCard> createState() => _FudSecurityLoginCardState();
}

class _FudSecurityLoginCardState extends ConsumerState<FudSecurityLoginCard> {
  BiometricCapability _capability = BiometricCapability.unsupported;
  bool _biometricEnabled = false;
  bool _appLockEnabled = false;
  late bool _hasPin;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _hasPin = widget.hasPin;
    _loadSecuritySettings();
  }

  @override
  void didUpdateWidget(covariant FudSecurityLoginCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hasPin != widget.hasPin) {
      _hasPin = widget.hasPin;
    }
  }

  Future<void> _loadSecuritySettings() async {
    final storage = ref.read(tokenStorageProvider);
    final bio = ref.read(biometricAuthServiceProvider);
    final results = await Future.wait([
      bio.checkCapability(),
      storage.isBiometricEnabled(),
      storage.isAppLockEnabled(),
    ]);
    if (!mounted) return;
    setState(() {
      _capability = results[0] as BiometricCapability;
      _biometricEnabled = results[1] as bool;
      _appLockEnabled = results[2] as bool;
      _loading = false;
    });
  }

  Future<void> _openPinDialog() async {
    final currentCtrl = TextEditingController();
    final pinCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? dialogError;
    bool saving = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FudColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(FudTheme.radiusMd)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _hasPin ? 'Change Login PIN' : 'Set Login PIN',
                style: FudTypography.headlineSm(),
              ),
              const SizedBox(height: 4),
              Text(
                'Use a 4 to 6 digit PIN to sign in quickly without waiting for Email OTP.',
                style: FudTypography.bodySm(),
              ),
              const SizedBox(height: 14),
              if (dialogError != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: FudColors.dangerContainer,
                    borderRadius: BorderRadius.circular(FudTheme.radiusSm),
                    border: Border.all(color: FudColors.danger),
                  ),
                  child: Text(
                    dialogError!,
                    style: FudTypography.bodySm(color: FudColors.onDangerContainer),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (_hasPin) ...[
                TextField(
                  controller: currentCtrl,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 6,
                  decoration: const InputDecoration(
                    labelText: 'Current PIN',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 10),
              ],
              TextField(
                controller: pinCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: 'New PIN (4–6 digits)',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: confirmCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: 'Confirm New PIN',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 16),
              FudPrimaryButton(
                label: _hasPin ? 'Update Login PIN' : 'Save Login PIN',
                icon: Icons.pin,
                isLoading: saving,
                onPressed: () async {
                  final pin = pinCtrl.text.trim();
                  final confirm = confirmCtrl.text.trim();
                  if (!RegExp(r'^\d{4,6}$').hasMatch(pin)) {
                    setSheetState(() => dialogError = 'Enter 4 to 6 numeric digits.');
                    return;
                  }
                  if (pin != confirm) {
                    setSheetState(() => dialogError = 'PINs do not match.');
                    return;
                  }
                  setSheetState(() {
                    saving = true;
                    dialogError = null;
                  });
                  try {
                    await ref.read(fudApiClientProvider).setLoginPin(
                          pin: pin,
                          currentPin: _hasPin ? currentCtrl.text.trim() : null,
                        );
                    if (ctx.mounted) Navigator.of(ctx).pop(true);
                  } on DioException catch (e) {
                    final msg = (e.response?.data is Map)
                        ? e.response!.data['message']?.toString()
                        : null;
                    setSheetState(() {
                      saving = false;
                      dialogError = msg ?? 'Could not save PIN. Check your connection.';
                    });
                  } catch (_) {
                    setSheetState(() {
                      saving = false;
                      dialogError = 'Could not save PIN. Please retry.';
                    });
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );

    currentCtrl.dispose();
    pinCtrl.dispose();
    confirmCtrl.dispose();

    if (saved == true && mounted) {
      setState(() => _hasPin = true);
      widget.onPinSaved?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Login PIN saved. You can now sign in with your PIN.'),
          backgroundColor: FudColors.primary,
        ),
      );
    }
  }

  Future<void> _toggleBiometrics(bool enable) async {
    final storage = ref.read(tokenStorageProvider);
    if (enable) {
      final ok = await ref.read(biometricAuthServiceProvider).authenticate(
            reason: 'Confirm ${_capability.label} to enable quick unlock for FUD Bike',
          );
      if (!ok) return;
      await storage.setBiometricEnabled(true);
      await storage.setAppLockEnabled(true);
      if (!mounted) return;
      setState(() {
        _biometricEnabled = true;
        _appLockEnabled = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${_capability.label} quick unlock enabled.'),
          backgroundColor: FudColors.primary,
        ),
      );
    } else {
      await storage.setBiometricEnabled(false);
      if (!mounted) return;
      setState(() => _biometricEnabled = false);
    }
  }

  Future<void> _toggleAppLock(bool enable) async {
    if (enable && !_hasPin && !_biometricEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Set a Login PIN or enable Biometrics first.')),
      );
      return;
    }
    await ref.read(tokenStorageProvider).setAppLockEnabled(enable);
    if (!mounted) return;
    setState(() => _appLockEnabled = enable);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Quick Sign-In & Security', style: FudTypography.titleMd()),
                FudStatusBadge(
                  label: _hasPin ? 'PIN Active' : 'Set PIN',
                  tone: _hasPin ? FudBadgeTone.success : FudBadgeTone.warning,
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.pin, color: FudColors.primary),
            title: Text(
              _hasPin ? 'Change Login PIN' : 'Set 4–6 Digit Login PIN',
              style: FudTypography.labelMd(),
            ),
            subtitle: Text(
              _hasPin
                  ? 'Sign in instantly with your PIN instead of Email OTP'
                  : 'Create a PIN so returning sign-ins skip Email OTP',
              style: FudTypography.bodySm(),
            ),
            trailing: OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onPressed: _openPinDialog,
              child: Text(_hasPin ? 'Change' : 'Set PIN'),
            ),
          ),
          if (!_loading && _capability.supported) ...[
            const Divider(height: 1, color: FudColors.outlineVariant),
            SwitchListTile(
              secondary: Icon(
                _capability.hasFace ? Icons.face : Icons.fingerprint,
                color: FudColors.primary,
              ),
              title: Text(
                'Use ${_capability.label}',
                style: FudTypography.labelMd(),
              ),
              subtitle: Text(
                'Unlock FUD Bike quickly with your device ${_capability.label.toLowerCase()}',
                style: FudTypography.bodySm(),
              ),
              activeThumbColor: FudColors.primary,
              value: _biometricEnabled,
              onChanged: _toggleBiometrics,
            ),
          ],
          if (!_loading && (_hasPin || _biometricEnabled)) ...[
            const Divider(height: 1, color: FudColors.outlineVariant),
            SwitchListTile(
              secondary: const Icon(Icons.lock_clock, color: FudColors.primary),
              title: Text('Lock App on Restart', style: FudTypography.labelMd()),
              subtitle: Text(
                'Stay logged in across phone restarts and unlock with ${_biometricEnabled ? _capability.label : 'PIN'}',
                style: FudTypography.bodySm(),
              ),
              activeThumbColor: FudColors.primary,
              value: _appLockEnabled,
              onChanged: _toggleAppLock,
            ),
          ],
        ],
      ),
    );
  }
}
