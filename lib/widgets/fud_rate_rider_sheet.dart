import 'package:flutter/material.dart';
import '../theme/fud_colors.dart';
import '../theme/fud_typography.dart';
import '../theme/fud_widgets.dart';

enum FudRatingTarget { rider, passenger }

/// Shared star-rating modal sheet with star-aware review suggestions (1★ to 5★)
/// for both Students rating a Rider and Bikers rating a Passenger.
class FudRateRiderSheet extends StatefulWidget {
  const FudRateRiderSheet({
    super.key,
    required this.riderName,
    this.plateNumber,
    required this.routeLabel,
    required this.onSubmit,
    this.target = FudRatingTarget.rider,
  });

  final String riderName;
  final String? plateNumber;
  final String routeLabel;
  final Future<void> Function(int rating, String? note) onSubmit;
  final FudRatingTarget target;

  @override
  State<FudRateRiderSheet> createState() => _FudRateRiderSheetState();
}

class _FudRateRiderSheetState extends State<FudRateRiderSheet> {
  static const Map<int, List<String>> _riderTagsByStar = {
    1: [
      'Rough driving',
      'Rude attitude',
      'Unpleasant smell',
      'Argued over fare',
      'Unsafe bike condition',
      'Wrong route',
    ],
    2: [
      'Late pickup',
      'Too fast / bumpy',
      'Unpleasant smell',
      'Poor communication',
      'Uncomfortable ride',
    ],
    3: [
      'Average ride',
      'Slightly late',
      'Could drive smoother',
      'Fair communication',
      'Okay attitude',
    ],
    4: [
      'Safe & good ride',
      'Polite rider',
      'Clean bike',
      'Smooth route',
      'Friendly',
    ],
    5: [
      'Very smooth ride',
      'Fast pickup',
      'Polite & respectful',
      'Clean & neat bike',
      'Knows campus well',
    ],
  };

  static const Map<int, List<String>> _passengerTagsByStar = {
    1: [
      'Refused agreed fare',
      'Rude / disrespectful',
      'Too much complaint',
      'Unsafe movement on bike',
      'Wrong pickup / no-show',
    ],
    2: [
      'Impatient',
      'Too much complaint',
      'Noisy / distracting',
      'Kept me waiting',
      'Difficult drop-off',
    ],
    3: [
      'Slightly late at pickup',
      'Average trip',
      'Okay communication',
      'Minor delay',
    ],
    4: [
      'Polite passenger',
      'Ready at pickup',
      'Respectful',
      'Clear directions',
      'Smooth payment',
    ],
    5: [
      'Very respectful',
      'Ready on time',
      'Calm & polite',
      'Easy pickup & drop-off',
      'Fast payment',
    ],
  };

  final _noteCtrl = TextEditingController();
  final Set<String> _selectedTags = {};
  int _rating = 5;
  bool _submitting = false;

  List<String> get _currentTags {
    final map = widget.target == FudRatingTarget.passenger
        ? _passengerTagsByStar
        : _riderTagsByStar;
    return map[_rating] ?? const [];
  }

  String get _ratingDescriptor => switch (_rating) {
        1 => 'Very Poor',
        2 => 'Needs Improvement',
        3 => 'Fair',
        4 => 'Good',
        _ => 'Excellent',
      };

  Color get _ratingToneColor => switch (_rating) {
        1 || 2 => FudColors.danger,
        3 => FudColors.warning,
        _ => FudColors.primary,
      };

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  void _selectStar(int star) {
    setState(() {
      _rating = star;
      final allowed = _currentTags.toSet();
      _selectedTags.removeWhere((tag) => !allowed.contains(tag));
    });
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
    final isPassenger = widget.target == FudRatingTarget.passenger;
    final tags = _currentTags;

    return SingleChildScrollView(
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
          Text(
            isPassenger ? 'Rate Your Passenger' : 'Rate Your Rider',
            style: FudTypography.headlineSm(),
          ),
          const SizedBox(height: 4),
          Text(
            '${widget.riderName}${widget.plateNumber != null ? ' • ${widget.plateNumber}' : ''} — ${widget.routeLabel}',
            style: FudTypography.bodySm(),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              final star = index + 1;
              final filled = star <= _rating;
              return IconButton(
                key: Key('rate_star_$star'),
                onPressed: _submitting ? null : () => _selectStar(star),
                iconSize: 36,
                icon: Icon(
                  filled ? Icons.star_rounded : Icons.star_border_rounded,
                  color: filled ? FudColors.accent : FudColors.outline,
                ),
              );
            }),
          ),
          Center(
            child: Text(
              '$_rating Star${_rating > 1 ? 's' : ''} — $_ratingDescriptor',
              style: FudTypography.labelMd(color: _ratingToneColor),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _rating <= 2
                ? 'What went wrong?'
                : (_rating == 3 ? 'What could be better?' : 'What went well?'),
            style: FudTypography.labelSm(),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: tags.map((tag) {
              final active = _selectedTags.contains(tag);
              final isLow = _rating <= 2;
              return FilterChip(
                selected: active,
                selectedColor: isLow ? FudColors.dangerContainer : FudColors.primaryContainer,
                checkmarkColor: isLow ? FudColors.danger : FudColors.primary,
                label: Text(
                  tag,
                  style: FudTypography.labelSm(
                    color: active
                        ? (isLow ? FudColors.onDangerContainer : FudColors.onPrimaryContainer)
                        : FudColors.onSurface,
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
            decoration: InputDecoration(
              labelText: 'Additional note (optional)',
              hintText: isPassenger
                  ? 'Add any details about this passenger...'
                  : 'Share more about your ride...',
              counterText: '',
            ),
          ),
          const SizedBox(height: 14),
          FudPrimaryButton(
            label: 'Submit $_rating-Star Rating',
            icon: Icons.star_rounded,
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
