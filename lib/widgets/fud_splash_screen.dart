import 'package:flutter/material.dart';
import '../theme/fud_colors.dart';
import '../theme/fud_theme.dart';
import '../theme/fud_typography.dart';
import 'fud_bike_loader.dart';

/// Branded full-screen FUD Bike splash shown on app startup while restoring session.
class FudSplashScreen extends StatelessWidget {
  const FudSplashScreen({
    super.key,
    required this.roleLabel,
    this.statusMessage,
  });

  final String roleLabel;
  final String? statusMessage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF083A18),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
          child: Column(
            children: [
              const Spacer(flex: 3),
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Image.asset(
                  'assets/images/fud_logo.png',
                  package: 'fud_core',
                  width: 118,
                  height: 118,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: FudColors.accent,
                      borderRadius: BorderRadius.circular(FudTheme.radiusMd),
                    ),
                    child: const Icon(
                      Icons.two_wheeler,
                      size: 44,
                      color: FudColors.onAccent,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'FUD BIKE',
                style: FudTypography.headlineMd(color: FudColors.onPrimaryDark),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: FudColors.primary,
                  borderRadius: BorderRadius.circular(FudTheme.radiusSm),
                ),
                child: Text(
                  roleLabel,
                  style: FudTypography.labelSm(color: FudColors.primaryContainer),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Federal University Dutse',
                style: FudTypography.bodySm(
                  color: FudColors.primaryContainer.withValues(alpha: 0.85),
                ),
              ),
              const Spacer(flex: 3),
              const FudBikeLoader(
                width: 124,
                height: 54,
                bikeColor: FudColors.onPrimaryDark,
                accentColor: FudColors.accent,
                trackColor: FudColors.primary,
              ),
              if (statusMessage != null) ...[
                const SizedBox(height: 10),
                Text(
                  statusMessage!,
                  style: FudTypography.bodySm(
                    color: FudColors.primaryContainer.withValues(alpha: 0.8),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
