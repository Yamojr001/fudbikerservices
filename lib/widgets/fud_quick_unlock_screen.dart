import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../auth/biometric_auth_service.dart';
import '../models/user_model.dart';
import '../providers/core_providers.dart';
import '../theme/fud_colors.dart';
import '../theme/fud_theme.dart';
import '../theme/fud_typography.dart';
import '../theme/fud_widgets.dart';

/// Quick Unlock gate shown when a persisted user has enabled Biometrics (Fingerprint/Face ID)
/// or PIN Lock on restart. Keeps the user logged in without requiring Email OTP.
class FudQuickUnlockScreen extends ConsumerStatefulWidget {
  const FudQuickUnlockScreen({
    super.key,
    required this.user,
    required this.appRoleLabel,
    required this.onUnlocked,
    required this.onSwitchAccount,
  });

  final FudUser user;
  final String appRoleLabel;
  final VoidCallback onUnlocked;
  final Future<void> Function() onSwitchAccount;

  @override
  ConsumerState<FudQuickUnlockScreen> createState() => _FudQuickUnlockScreenState();
}

class _FudQuickUnlockScreenState extends ConsumerState<FudQuickUnlockScreen> {
  final _pinController = TextEditingController();
  BiometricCapability _capability = BiometricCapability.unsupported;
  bool _biometricEnabled = false;
  bool _verifying = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initBiometrics();
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _initBiometrics() async {
    final storage = ref.read(tokenStorageProvider);
    final bio = ref.read(biometricAuthServiceProvider);
    final cap = await bio.checkCapability();
    final enabled = await storage.isBiometricEnabled();
    if (!mounted) return;
    setState(() {
      _capability = cap;
      _biometricEnabled = cap.supported && enabled;
    });
    if (cap.supported && enabled) {
      await _unlockWithBiometrics();
    }
  }

  Future<void> _unlockWithBiometrics() async {
    setState(() => _error = null);
    final ok = await ref.read(biometricAuthServiceProvider).authenticate(
          reason: 'Unlock your FUD Bike ${widget.appRoleLabel} account',
        );
    if (!mounted) return;
    if (ok) {
      widget.onUnlocked();
    } else {
      setState(() => _error = '${_capability.label} cancelled. Try again or enter your PIN.');
    }
  }

  Future<void> _unlockWithPin() async {
    final pin = _pinController.text.trim();
    if (!RegExp(r'^\d{4,6}$').hasMatch(pin)) {
      setState(() => _error = 'Enter your 4 to 6 digit Login PIN.');
      return;
    }

    setState(() {
      _verifying = true;
      _error = null;
    });

    final api = ref.read(fudApiClientProvider);
    try {
      await api.loginWithPin(email: widget.user.email, pin: pin);
      if (mounted) widget.onUnlocked();
      return;
    } catch (_) {
      // If offline right after reboot, fall back to verifying against stored local PIN digest
      final offlineOk = await api.verifyOfflinePin(widget.user.email, pin);
      if (!mounted) return;
      if (offlineOk) {
        widget.onUnlocked();
        return;
      }
      setState(() {
        _verifying = false;
        _error = 'Incorrect Login PIN.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayName = widget.user.fullName?.trim().isNotEmpty == true
        ? widget.user.fullName!
        : widget.user.email;

    return Scaffold(
      backgroundColor: FudColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 30,
                    backgroundColor: FudColors.primaryContainer,
                    child: Text(
                      displayName.substring(0, 1).toUpperCase(),
                      style: FudTypography.headlineMd(color: FudColors.onPrimaryContainer),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Welcome back, $displayName',
                  style: FudTypography.headlineSm(),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  widget.user.email,
                  style: FudTypography.bodySm(),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 22),

                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: FudColors.dangerContainer,
                      borderRadius: BorderRadius.circular(FudTheme.radiusMd),
                      border: Border.all(color: FudColors.danger),
                    ),
                    child: Text(
                      _error!,
                      style: FudTypography.bodySm(color: FudColors.onDangerContainer),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                if (_biometricEnabled) ...[
                  FudSecondaryButton(
                    label: 'Unlock with ${_capability.label}',
                    icon: _capability.hasFace ? Icons.face : Icons.fingerprint,
                    onPressed: _unlockWithBiometrics,
                  ),
                  const SizedBox(height: 14),
                ],

                if (widget.user.hasPin) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Enter Login PIN', style: FudTypography.labelMd()),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _pinController,
                            keyboardType: TextInputType.number,
                            obscureText: true,
                            maxLength: 6,
                            textAlign: TextAlign.center,
                            style: FudTypography.headlineSm(),
                            decoration: const InputDecoration(
                              hintText: '••••',
                              counterText: '',
                            ),
                            onSubmitted: (_) => _unlockWithPin(),
                          ),
                          const SizedBox(height: 14),
                          FudPrimaryButton(
                            label: 'Unlock with PIN',
                            icon: Icons.lock_open,
                            isLoading: _verifying,
                            onPressed: _unlockWithPin,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                TextButton(
                  onPressed: widget.onSwitchAccount,
                  child: Text(
                    'Switch Account / Sign Out',
                    style: FudTypography.labelMd(color: FudColors.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
