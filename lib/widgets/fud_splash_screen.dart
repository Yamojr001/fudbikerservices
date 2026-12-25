import 'package:flutter/material.dart';
import '../theme/fud_colors.dart';
import '../theme/fud_theme.dart';
import '../theme/fud_typography.dart';
import 'fud_bike_loader.dart';

/// Branded full-screen FUD Bike splash featuring the iconic Federal University Dutse Main Gate,
/// the official FUD BIKE logo in the upper sky area, and the animated bike loader on the road below.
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
      backgroundColor: const Color(0xFF062E22),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Full-bleed Federal University Dutse Main Gate splash artwork
          Image.asset(
            'assets/images/fud_splash_bg.png',
            package: 'fud_core',
            fit: BoxFit.cover,
            alignment: Alignment.bottomCenter,
            errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF062E22)),
          ),
          // Subtle top & bottom gradient scrim so logo & loader remain crisp without hiding the FUD Gate
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.45, 0.72, 1.0],
                colors: [
                  Color(0x9905241B),
                  Color(0x3305241B),
                  Color(0x2205241B),
                  Color(0xB8041C15),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 28),
              child: Column(
                children: [
                  const Spacer(flex: 2),
                  // Official FUD BIKE logo positioned cleanly in the upper sky above the FUD Gate
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                        width: 1.5,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x55000000),
                          blurRadius: 18,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Image.asset(
                        'assets/images/fud_logo.png',
                        package: 'fud_core',
                        width: 108,
                        height: 108,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 88,
                          height: 88,
                          color: FudColors.accent,
                          child: const Icon(
                            Icons.two_wheeler,
                            size: 44,
                            color: FudColors.onAccent,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'FUD BIKE',
                    style: FudTypography.headlineMd(color: Colors.white),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xCC0F4D2A),
                      borderRadius: BorderRadius.circular(FudTheme.radiusSm),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                    ),
                    child: Text(
                      roleLabel,
                      style: FudTypography.labelSm(color: FudColors.primaryContainer),
                    ),
                  ),
                  const Spacer(flex: 5),
                  // Animated bike gliding smoothly along the bottom road area
                  const FudBikeLoader(
                    width: 124,
                    height: 52,
                    bikeColor: Colors.white,
                    accentColor: FudColors.accent,
                    trackColor: Color(0xAA4ADE80),
                  ),
                  if (statusMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      statusMessage!,
                      style: FudTypography.bodySm(
                        color: Colors.white.withValues(alpha: 0.88),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 4),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
