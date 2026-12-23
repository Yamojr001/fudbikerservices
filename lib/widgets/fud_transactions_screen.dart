import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/wallet_models.dart';
import '../providers/core_providers.dart';
import '../theme/fud_colors.dart';
import '../theme/fud_theme.dart';
import '../theme/fud_typography.dart';
import '../theme/fud_widgets.dart';

enum _TxnFilter {
  all('All', null, null),
  credits('Credits', null, 'CREDIT'),
  debits('Debits', null, 'DEBIT'),
  topUps('Top-Ups', 'WALLET_TOPUP', null),
  rides('Rides', 'WALLET_TRIP', null),
  fees('App Fees', 'CASH_TRIP_FEE', null);

  const _TxnFilter(this.label, this.typeParam, this.directionParam);
  final String label;
  final String? typeParam;
  final String? directionParam;
}

/// Full dedicated Transactions & Ledger history page shared by both the Student and Biker apps.
/// Auto-refreshes live over Socket.IO (`wallet:updated`) and supports filtering & receipt inspection.
class FudTransactionsScreen extends ConsumerStatefulWidget {
  const FudTransactionsScreen({
    super.key,
    this.title = 'Transactions',
    this.isBiker = false,
  });

  final String title;
  final bool isBiker;

  @override
  ConsumerState<FudTransactionsScreen> createState() => _FudTransactionsScreenState();
}

class _FudTransactionsScreenState extends ConsumerState<FudTransactionsScreen> {
  _TxnFilter _filter = _TxnFilter.all;
  bool _loading = true;
  String? _error;
  WalletTransactionsPageData? _data;
  StreamSubscription<Map<String, dynamic>>? _walletSocketSub;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
    final socket = ref.read(fudSocketClientProvider);
    _walletSocketSub = socket.walletUpdatedStream.listen((_) {
      _loadTransactions(silent: true);
    });
    socket.requestWalletCheck();
  }

  @override
  void dispose() {
    _walletSocketSub?.cancel();
    super.dispose();
  }

  Future<void> _loadTransactions({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final result = await ref.read(fudApiClientProvider).getWalletTransactions(
            type: _filter.typeParam,
            direction: _filter.directionParam,
            limit: 80,
          );
      if (!mounted) return;
      setState(() {
        _data = result;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load your wallet transactions. Pull to retry.';
      });
    }
  }

  void _showReceipt(WalletTransaction tx) {
    final isCredit = tx.amountKobo >= 0;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: FudColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(FudTheme.radiusMd)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Transaction Receipt', style: FudTypography.headlineSm()),
                FudStatusBadge(
                  label: isCredit ? 'CREDIT' : 'DEBIT',
                  tone: isCredit ? FudBadgeTone.success : FudBadgeTone.warning,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Center(
              child: NairaText(
                kobo: tx.amountKobo,
                showSign: true,
                style: FudTypography.displayMobile(
                  color: isCredit ? FudColors.primary : FudColors.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 16),
            _ReceiptRow(label: 'Description', value: tx.description ?? _formatType(tx.type)),
            _ReceiptRow(label: 'Category', value: _formatType(tx.type)),
            _ReceiptRow(
              label: 'Date & Time',
              value: tx.createdAt.toLocal().toString().substring(0, 19),
            ),
            _ReceiptRow(label: 'Reference', value: tx.reference, monospace: true),
            if (tx.tripId != null)
              _ReceiptRow(label: 'Trip ID', value: tx.tripId!, monospace: true),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                await Clipboard.setData(ClipboardData(text: tx.reference));
                if (ctx.mounted) {
                  Navigator.of(ctx).pop();
                }
                if (mounted) {
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Transaction reference copied.')),
                  );
                }
              },
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Copy Reference'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatType(String raw) {
    return switch (raw) {
      'WALLET_TOPUP' => 'Wallet Top-Up',
      'WALLET_TRIP' => widget.isBiker ? 'Wallet Ride Payout' : 'Wallet Ride Payment',
      'CASH_TRIP_FEE' => 'Cash Ride ₦10 App Fee',
      'ADJUSTMENT' => 'Account Adjustment',
      _ => raw.replaceAll('_', ' '),
    };
  }

  @override
  Widget build(BuildContext context) {
    final filters = widget.isBiker
        ? _TxnFilter.values
        : _TxnFilter.values.where((f) => f != _TxnFilter.fees).toList();

    return Scaffold(
      backgroundColor: FudColors.background,
      appBar: AppBar(
        title: Text(widget.title, style: FudTypography.headlineSm()),
        actions: [
          IconButton(
            tooltip: 'Refresh transactions',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(fudSocketClientProvider).requestWalletCheck();
              _loadTransactions();
            },
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: FudColors.outlineVariant),
        ),
      ),
      body: Column(
        children: [
          if (_data != null)
            Container(
              color: FudColors.surface,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: _SummaryCell(
                      label: 'Balance',
                      kobo: _data!.balanceKobo,
                      color: FudColors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SummaryCell(
                      label: 'Total In',
                      kobo: _data!.totalCreditsKobo,
                      color: FudColors.success,
                      showSign: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SummaryCell(
                      label: 'Total Out',
                      kobo: -_data!.totalDebitsKobo,
                      color: FudColors.onSurface,
                      showSign: true,
                    ),
                  ),
                ],
              ),
            ),

          // Filter chips bar
          Container(
            color: FudColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: filters.map((item) {
                  final active = _filter == item;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      selected: active,
                      selectedColor: FudColors.primaryContainer,
                      label: Text(
                        item.label,
                        style: FudTypography.labelSm(
                          color: active ? FudColors.onPrimaryContainer : FudColors.onSurfaceVariant,
                        ),
                      ),
                      onSelected: (_) {
                        if (_filter != item) {
                          setState(() => _filter = item);
                          _loadTransactions();
                        }
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const Divider(height: 1, color: FudColors.outlineVariant),

          Expanded(
            child: _loading && _data == null
                ? const FudStateView.loading(message: 'Loading ledger transactions...')
                : _error != null && _data == null
                    ? FudStateView.error(
                        message: _error!,
                        onRetry: _loadTransactions,
                      )
                    : RefreshIndicator(
                        onRefresh: _loadTransactions,
                        child: (_data?.transactions.isEmpty ?? true)
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.all(24),
                                children: [
                                  FudStateView.empty(
                                    title: 'No transactions yet',
                                    message: _filter == _TxnFilter.all
                                        ? 'Your deposits, ride fares, and app fee settlements appear here automatically.'
                                        : 'No ${_filter.label.toLowerCase()} transactions recorded yet.',
                                  ),
                                ],
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: _data!.transactions.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 8),
                                itemBuilder: (context, idx) {
                                  final tx = _data!.transactions[idx];
                                  final isCredit = tx.amountKobo >= 0;
                                  return Card(
                                    margin: EdgeInsets.zero,
                                    child: ListTile(
                                      onTap: () => _showReceipt(tx),
                                      leading: Container(
                                        width: 38,
                                        height: 38,
                                        decoration: BoxDecoration(
                                          color: isCredit
                                              ? FudColors.successContainer
                                              : FudColors.warningContainer,
                                          borderRadius: BorderRadius.circular(FudTheme.radiusMd),
                                        ),
                                        child: Icon(
                                          isCredit ? Icons.south_west : Icons.north_east,
                                          size: 18,
                                          color: isCredit
                                              ? FudColors.onSuccessContainer
                                              : FudColors.onWarningContainer,
                                        ),
                                      ),
                                      title: Text(
                                        tx.description ?? _formatType(tx.type),
                                        style: FudTypography.labelMd(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      subtitle: Text(
                                        '${_formatType(tx.type)} • ${tx.createdAt.toLocal().toString().substring(0, 16)}',
                                        style: FudTypography.bodySm(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      trailing: NairaText(
                                        kobo: tx.amountKobo,
                                        showSign: true,
                                        style: FudTypography.labelLg(
                                          color: isCredit ? FudColors.primary : FudColors.warning,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCell extends StatelessWidget {
  const _SummaryCell({
    required this.label,
    required this.kobo,
    required this.color,
    this.showSign = false,
  });

  final String label;
  final int kobo;
  final Color color;
  final bool showSign;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: FudColors.background,
        borderRadius: BorderRadius.circular(FudTheme.radiusMd),
        border: Border.all(color: FudColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: FudTypography.labelSm()),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: NairaText(
              kobo: kobo,
              showSign: showSign,
              style: FudTypography.labelLg(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({
    required this.label,
    required this.value,
    this.monospace = false,
  });

  final String label;
  final String value;
  final bool monospace;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: FudTypography.bodySm()),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: monospace
                  ? FudTypography.labelSm().copyWith(fontFamily: 'monospace')
                  : FudTypography.labelMd(),
            ),
          ),
        ],
      ),
    );
  }
}
