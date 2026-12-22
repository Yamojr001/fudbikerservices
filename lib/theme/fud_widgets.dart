import 'package:flutter/material.dart';
import '../utils/naira_formatter.dart';
import 'fud_colors.dart';
import 'fud_theme.dart';
import 'fud_typography.dart';

enum FudBadgeTone {
  success,
  warning,
  danger,
  primary,
  accent,
}

class FudStatusBadge extends StatelessWidget {
  const FudStatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
  });

  final String label;
  final FudBadgeTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      FudBadgeTone.success => (FudColors.successContainer, FudColors.onSuccessContainer),
      FudBadgeTone.warning => (FudColors.warningContainer, FudColors.onWarningContainer),
      FudBadgeTone.danger => (FudColors.dangerContainer, FudColors.onDangerContainer),
      FudBadgeTone.primary => (FudColors.primaryContainer, FudColors.onPrimaryContainer),
      FudBadgeTone.accent => (FudColors.accentContainer, FudColors.onAccentContainer),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(FudTheme.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
          ],
          Text(label, style: FudTypography.labelSm(color: fg)),
        ],
      ),
    );
  }
}

/// Single primary Amber CTA button per screen (Request a Bike, Accept Trip, Verify PIN).
class FudPrimaryButton extends StatelessWidget {
  const FudPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: FilledButton(
        onPressed: isLoading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: FudColors.accent,
          foregroundColor: FudColors.onAccent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(FudTheme.radiusMd),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: FudColors.onAccent,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Text(label, style: FudTypography.labelLg(color: FudColors.onAccent)),
                ],
              ),
      ),
    );
  }
}

class FudSecondaryButton extends StatelessWidget {
  const FudSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 44,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: FudColors.primary,
          foregroundColor: FudColors.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(FudTheme.radiusMd),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18),
              const SizedBox(width: 6),
            ],
            Text(label, style: FudTypography.labelLg(color: FudColors.onPrimary)),
          ],
        ),
      ),
    );
  }
}

/// Emergency SOS button that ALWAYS prompts for confirmation to prevent accidental alerts
/// (Technical Design Guide Section 10).
class FudSosButton extends StatelessWidget {
  const FudSosButton({
    super.key,
    required this.onConfirmedSos,
    this.label = 'Security SOS',
    this.compact = false,
  });

  final Future<void> Function() onConfirmedSos;
  final String label;
  final bool compact;

  Future<void> _confirmAndTrigger(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FudTheme.radiusMd),
        ),
        title: Text(
          'Alert FUD Security Division?',
          style: FudTypography.titleMd(color: FudColors.onDangerContainer),
        ),
        content: Text(
          'This immediately sends an SOS alert to FUD Security and unlocks your live trip route for rapid response.',
          style: FudTypography.bodyMd(),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: FudColors.danger,
              foregroundColor: FudColors.onDanger,
              minimumSize: const Size(0, 42),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Send SOS Now'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await onConfirmedSos();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: FilledButton(
        onPressed: () => _confirmAndTrigger(context),
        style: FilledButton.styleFrom(
          backgroundColor: FudColors.danger,
          foregroundColor: FudColors.onDanger,
          padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(FudTheme.radiusMd),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emergency, size: 18),
            const SizedBox(width: 6),
            Text(label, style: FudTypography.labelMd(color: FudColors.onDanger)),
          ],
        ),
      ),
    );
  }
}

class NairaText extends StatelessWidget {
  const NairaText({
    super.key,
    required this.kobo,
    this.style,
    this.showSign = false,
  });

  final int kobo;
  final TextStyle? style;
  final bool showSign;

  @override
  Widget build(BuildContext context) {
    return Text(
      NairaFormatter.formatKobo(kobo, showSign: showSign),
      style: style ?? FudTypography.metricMd(),
    );
  }
}

/// Consistent loading, empty, and retryable error state container for slow campus data.
class FudStateView extends StatelessWidget {
  const FudStateView.loading({super.key, this.message = 'Loading...'})
      : _mode = _FudStateMode.loading,
        title = null,
        onRetry = null,
        actionLabel = null;

  const FudStateView.empty({
    super.key,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onRetry,
  }) : _mode = _FudStateMode.empty;

  const FudStateView.error({
    super.key,
    this.title = 'Connection issue',
    required this.message,
    required this.onRetry,
    this.actionLabel = 'Retry',
  }) : _mode = _FudStateMode.error;

  final _FudStateMode _mode;
  final String? title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_mode == _FudStateMode.loading) ...[
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: FudColors.primary),
              ),
              const SizedBox(height: 12),
              Text(message, style: FudTypography.bodyMd(color: FudColors.onSurfaceVariant)),
            ] else ...[
              Icon(
                _mode == _FudStateMode.error ? Icons.wifi_off : Icons.inbox_outlined,
                size: 36,
                color: _mode == _FudStateMode.error ? FudColors.danger : FudColors.outline,
              ),
              const SizedBox(height: 12),
              if (title != null)
                Text(
                  title!,
                  style: FudTypography.titleMd(),
                  textAlign: TextAlign.center,
                ),
              const SizedBox(height: 6),
              Text(
                message,
                style: FudTypography.bodySm(),
                textAlign: TextAlign.center,
              ),
              if (onRetry != null && actionLabel != null) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: 160,
                  child: OutlinedButton(
                    onPressed: onRetry,
                    child: Text(actionLabel!),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

enum _FudStateMode { loading, empty, error }
