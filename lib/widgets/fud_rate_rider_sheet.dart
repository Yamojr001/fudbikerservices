import 'package:flutter/material.dart';
import '../theme/fud_colors.dart';
import '../theme/fud_typography.dart';
import '../theme/fud_widgets.dart';

/// Shared star-rating modal sheet shown to Students after a completed ride.
class FudRateRiderSheet extends StatefulWidget {
  const FudRateRiderSheet({
    super.key,
    required this.riderName,
    this.plateNumber,
    required this.routeLabel,
    required this.onSubmit,
  });

  final String riderName;
  final String? plateNumber;
  final String routeLabel;
  final Future<void> Function(int rating, String? note) onSubmit;

  @override
  State<FudRateRiderSheet> createState() => _FudRateRiderSheetState();
}

class _FudRateRiderSheetState extends State<FudRateRiderSheet> {
  static const _quickTags = [
    'Safe rider',
    'Fast pickup',
    'Polite & neat',
    'Knows campus well',
  ];

  final _noteCtrl = TextEditingController();
  final Set<String> _selectedTags = {};
  int _rating = 5;
  bool _submitting = false;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    setState(() => _submitting = true);
    final parts = <String>[
      ..._selectedTags,
      if (_noteCtrl.text.trim().isNotEmpty) _noteCtrl.text.trim(),
    ];
    try {
      await widget.onSubmit(_rating, parts.isEmpty ? null : parts.join(' · '));
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Rate Your Rider', style: FudTypography.headlineSm()),
          const SizedBox(height: 4),
          Text(
            '${widget.riderName}${widget.plateNumber != null ? ' • ${widget.plateNumber}' : ''} — ${widget.routeLabel}',
            style: FudTypography.bodySm(),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              final star = index + 1;
              final filled = star <= _rating;
              return IconButton(
                key: Key('rate_star_$star'),
                onPressed: _submitting ? null : () => setState(() => _rating = star),
                iconSize: 36,
                icon: Icon(
                  filled ? Icons.star : Icons.star_border,
                  color: filled ? FudColors.accent : FudColors.outline,
                ),
              );
            }),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _quickTags.map((tag) {
              final active = _selectedTags.contains(tag);
              return FilterChip(
                selected: active,
                selectedColor: FudColors.primaryContainer,
                label: Text(
                  tag,
                  style: FudTypography.labelSm(
                    color: active ? FudColors.onPrimaryContainer : FudColors.onSurface,
                  ),
                ),
                onSelected: (v) {
                  setState(() {
                    if (v) {
                      _selectedTags.add(tag);
                    } else {
                      _selectedTags.remove(tag);
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteCtrl,
            maxLength: 200,
            decoration: const InputDecoration(
              labelText: 'Optional feedback',
              hintText: 'How was your ride?',
              counterText: '',
            ),
          ),
          const SizedBox(height: 14),
          FudPrimaryButton(
            label: 'Submit $_rating-Star Rating',
            icon: Icons.star,
            isLoading: _submitting,
            onPressed: _handleSubmit,
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
            child: Text(
              'Skip for now',
              style: FudTypography.labelSm(color: FudColors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
