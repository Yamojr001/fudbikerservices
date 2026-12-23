import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

class BiometricCapability {
  const BiometricCapability({
    required this.supported,
    required this.label,
    required this.hasFace,
    required this.hasFingerprint,
  });

  final bool supported;
  final String label;
  final bool hasFace;
  final bool hasFingerprint;

  static const unsupported = BiometricCapability(
    supported: false,
    label: 'Biometrics',
    hasFace: false,
    hasFingerprint: false,
  );
}

/// Hardware-aware biometric authentication helper supporting Fingerprint & Face ID
/// whenever the device supports biometrics. Fails safely in tests or unsupported devices.
class BiometricAuthService {
  BiometricAuthService({LocalAuthentication? localAuth})
      : _auth = localAuth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  Future<BiometricCapability> checkCapability() async {
    try {
      final isSupported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      if (!isSupported || !canCheck) {
        return BiometricCapability.unsupported;
      }

      final available = await _auth.getAvailableBiometrics();
      if (available.isEmpty) {
        return BiometricCapability.unsupported;
      }

      final hasFace = available.contains(BiometricType.face);
      final hasFingerprint = available.contains(BiometricType.fingerprint) ||
          available.contains(BiometricType.strong);

      final label = hasFace && hasFingerprint
          ? 'Face ID / Fingerprint'
          : hasFace
              ? 'Face ID'
              : hasFingerprint
                  ? 'Fingerprint'
                  : 'Biometrics';

      return BiometricCapability(
        supported: true,
        label: label,
        hasFace: hasFace,
        hasFingerprint: hasFingerprint,
      );
    } on MissingPluginException {
      return BiometricCapability.unsupported;
    } on PlatformException {
      return BiometricCapability.unsupported;
    } catch (_) {
      return BiometricCapability.unsupported;
    }
  }

  Future<bool> authenticate({
    required String reason,
    bool biometricOnly = false,
  }) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: AuthenticationOptions(
          biometricOnly: biometricOnly,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }
}
