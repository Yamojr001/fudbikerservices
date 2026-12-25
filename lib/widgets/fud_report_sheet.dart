import 'package:flutter/material.dart';
import '../theme/fud_colors.dart';
import '../theme/fud_theme.dart';
import '../theme/fud_typography.dart';
import '../theme/fud_widgets.dart';

/// Shared safety incident report sheet — lets Bikers report a Passenger (or vice versa)
/// straight to FUD Security Division with audit logging.
class FudReportUserSheet extends StatefulWidget {
  const FudReportUserSheet({
    super.key,
    required this.title,
    required this.subtitle,
    required this.reasons,
    required this.onSubmit,
  });

  final String title;
  final String subtitle;
  final List<String> reasons;
  final Future<void> Function(String description) onSubmit;

  @override
  State<FudReportUserSheet> createState() => _FudReportUserSheetState();
}

class _FudReportUserSheetState extends State<FudReportUserSheet> {
  final _detailsCtrl = TextEditingController();
  late String _selectedReason;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedReason = widget.reasons.first;
  }

  @override
  void dispose() {
    _detailsCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    final extra = _detailsCtrl.text.trim();
    final description = extra.isEmpty ? _selectedReason : '$_selectedReason — $extra';
    try {
      await widget.onSubmit(description);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'Could not submit report. Check your connection and retry.';
      });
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
          Text(widget.title, style: FudTypography.headlineSm()),
          const SizedBox(height: 4),
          Text(widget.subtitle, style: FudTypography.bodySm()),
          const SizedBox(height: 14),
          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: FudColors.dangerContainer,
                borderRadius: BorderRadius.circular(FudTheme.radiusSm),
                border: Border.all(color: FudColors.danger),
              ),
              child: Text(
                _error!,
                style: FudTypography.bodySm(color: FudColors.onDangerContainer),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.reasons.map((reason) {
              final active = _selectedReason == reason;
              return ChoiceChip(
                selected: active,
                selectedColor: FudColors.warningContainer,
                label: Text(
                  reason,
                  style: FudTypography.labelSm(
                    color: active ? FudColors.onWarningContainer : FudColors.onSurface,
                  ),
                ),
                onSelected: (_) => setState(() => _selectedReason = reason),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _detailsCtrl,
            maxLines: 2,
            maxLength: 240,
            decoration: const InputDecoration(
              labelText: 'Additional details (optional)',
              hintText: 'Explain what happened for FUD Security review',
              counterText: '',
            ),
          ),
          const SizedBox(height: 14),
          FudPrimaryButton(
            label: 'Send Report to FUD Security',
            icon: Icons.flag_outlined,
            isLoading: _submitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
