import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/core_providers.dart';
import '../theme/fud_colors.dart';
import '../theme/fud_typography.dart';

/// Settings card allowing Students and Bikers to turn ride/arrival ringtone sounds On or Off
/// and preview the ringtone directly.
class FudRingtoneSettingsCard extends ConsumerStatefulWidget {
  const FudRingtoneSettingsCard({
    super.key,
    required this.subtitle,
  });

  final String subtitle;

  @override
  ConsumerState<FudRingtoneSettingsCard> createState() => _FudRingtoneSettingsCardState();
}

class _FudRingtoneSettingsCardState extends ConsumerState<FudRingtoneSettingsCard> {
  bool _enabled = true;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final enabled = await ref.read(fudAlertServiceProvider).loadSoundEnabled();
      if (mounted) {
        setState(() {
          _enabled = enabled;
          _loaded = true;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final alertService = ref.read(fudAlertServiceProvider);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _enabled ? Icons.notifications_active_outlined : Icons.notifications_off_outlined,
                  size: 20,
                  color: _enabled ? FudColors.primary : FudColors.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Ride & Arrival Ringtone', style: FudTypography.labelMd()),
                      Text(widget.subtitle, style: FudTypography.bodySm()),
                    ],
                  ),
                ),
                Switch(
                  value: _enabled,
                  activeThumbColor: FudColors.primary,
                  onChanged: !_loaded
                      ? null
                      : (val) async {
                          setState(() => _enabled = val);
                          await alertService.setSoundEnabled(val);
                        },
                ),
              ],
            ),
            if (_enabled) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: () => alertService.testRingtone(),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  icon: const Icon(Icons.volume_up_outlined, size: 16),
                  label: Text('Test Ringtone', style: FudTypography.labelSm()),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
