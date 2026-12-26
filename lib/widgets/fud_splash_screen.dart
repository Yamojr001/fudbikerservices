import 'package:flutter/material.dart';
import '../theme/fud_colors.dart';
import '../theme/fud_theme.dart';
import '../theme/fud_typography.dart';
import 'fud_bike_loader.dart';

/// Branded animated full-screen FUD Bike splash featuring the iconic Federal University Dutse
/// Main Gate, smooth logo entrance in the upper sky, and the animated bike loader on the road below.
class FudSplashScreen extends StatefulWidget {
  const FudSplashScreen({
    super.key,
    required this.roleLabel,
    this.statusMessage,
  });

  final String roleLabel;
  final String? statusMessage;

  @override
  State<FudSplashScreen> createState() => _FudSplashScreenState();
}

class _FudSplashScreenState extends State<FudSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final Animation<double> _fadeAnim;
  late final Animation<double> _scaleAnim;
  late final Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    )..forward();

    _fadeAnim = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOut,
    );
    _scaleAnim = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOutBack),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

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
                  // Animated FUD BIKE logo & title entrance in the upper sky above the FUD Gate
                  FadeTransition(
                    opacity: _fadeAnim,
                    child: SlideTransition(
                      position: _slideAnim,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ScaleTransition(
                            scale: _scaleAnim,
                            child: Container(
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
                              widget.roleLabel,
                              style: FudTypography.labelSm(color: FudColors.primaryContainer),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(flex: 5),
                  // Animated bike gliding smoothly along the bottom road area
                  const FudBikeLoader(
                    width: 132,
                    height: 54,
                    bikeColor: Colors.white,
                    accentColor: FudColors.accent,
                    trackColor: Color(0xCC4ADE80),
                  ),
                  if (widget.statusMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      widget.statusMessage!,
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
