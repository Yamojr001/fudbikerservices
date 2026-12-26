import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/models.dart';
import '../theme/fud_colors.dart';
import '../theme/fud_theme.dart';
import '../theme/fud_typography.dart';

/// Bank / Fintech-style official transport receipt sheet for both Students and Bikers,
/// supporting high-resolution PNG Download & native OS Share (WhatsApp, Files, Photos, Email).
class FudTripReceiptSheet extends StatefulWidget {
  const FudTripReceiptSheet({
    super.key,
    required this.trip,
    this.isBikerView = false,
  });

  final TripModel trip;
  final bool isBikerView;

  @override
  State<FudTripReceiptSheet> createState() => _FudTripReceiptSheetState();
}

class _FudTripReceiptSheetState extends State<FudTripReceiptSheet> {
  final GlobalKey _receiptCardKey = GlobalKey();
  bool _exporting = false;

  TripModel get trip => widget.trip;
  bool get isBikerView => widget.isBikerView;

  String get _receiptRef {
    final cleaned = trip.id.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();
    final suffix = cleaned.length > 10 ? cleaned.substring(cleaned.length - 10) : cleaned;
    return 'FUD-TR-$suffix';
  }

  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final hour12 = local.hour == 0 ? 12 : (local.hour > 12 ? local.hour - 12 : local.hour);
    final amPm = local.hour >= 12 ? 'PM' : 'AM';
    final min = local.minute.toString().padLeft(2, '0');
    return '${local.day.toString().padLeft(2, '0')} ${months[local.month - 1]} ${local.year} · $hour12:$min $amPm';
  }

  String _formatBankNaira(int kobo) {
    final negative = kobo < 0;
    final abs = kobo.abs();
    final naira = abs ~/ 100;
    final rem = (abs % 100).toString().padLeft(2, '0');
    final nairaStr = naira.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]},',
        );
    return '${negative ? '-' : ''}₦$nairaStr.$rem';
  }

  String _plainTextReceipt() {
    final isCancelled = trip.status == TripStatus.cancelled;
    final amountText = isCancelled
        ? '₦0.00'
        : _formatBankNaira(
            isBikerView && trip.paymentMethod == PaymentMethod.wallet
                ? trip.bikerNetWalletKobo
                : trip.fareKobo,
          );
    return [
      'FUD BIKE — OFFICIAL TRANSPORT RECEIPT',
      'Federal University Dutse',
      '-------------------------------------',
      'Ref: $_receiptRef',
      'Status: ${isCancelled ? 'CANCELLED' : 'SUCCESSFUL'}',
      'Date: ${_formatDateTime(trip.completedAt ?? trip.createdAt)}',
      'Pickup: ${trip.pickupLabel}',
      'Destination: ${trip.dropoffLabel}',
      if (isBikerView)
        'Passenger: ${trip.studentName ?? trip.student?.fullName ?? 'Verified FUD Student'}'
      else
        'Rider: ${trip.bikerName ?? 'Verified FUD Biker'} (${trip.bikerPlate ?? '—'})',
      'Payment: ${trip.paymentMethod == PaymentMethod.wallet ? 'Campus Wallet' : 'Cash'}',
      'Amount: $amountText',
    ].join('\n');
  }

  Future<Uint8List?> _captureReceiptPng() async {
    final boundary =
        _receiptCardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: 3.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  }

  Future<void> _shareReceiptImage() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final pngBytes = await _captureReceiptPng();
      if (pngBytes == null || kIsWeb) {
        await Share.share(_plainTextReceipt(), subject: 'FUD BIKE Receipt $_receiptRef');
        return;
      }
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/FUD_BIKE_Receipt_$_receiptRef.png');
      await file.writeAsBytes(pngBytes, flush: true);
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png', name: 'FUD_BIKE_Receipt_$_receiptRef.png')],
        text: 'FUD BIKE Official Transport Receipt — $_receiptRef',
        subject: 'FUD BIKE Receipt $_receiptRef',
      );
    } catch (_) {
      // Graceful fallback to clipboard if share sheet is unavailable
      await Clipboard.setData(ClipboardData(text: _plainTextReceipt()));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Receipt text copied to clipboard.')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _downloadReceiptImage() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final pngBytes = await _captureReceiptPng();
      if (pngBytes == null || kIsWeb) {
        await Clipboard.setData(ClipboardData(text: _plainTextReceipt()));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Receipt copied to clipboard.')),
          );
        }
        return;
      }

      Directory? targetDir;
      if (Platform.isAndroid) {
        final downloads = Directory('/storage/emulated/0/Download');
        if (await downloads.exists()) {
          targetDir = downloads;
        } else {
          targetDir = await getExternalStorageDirectory();
        }
      }
      targetDir ??= await getApplicationDocumentsDirectory();

      final fileName = 'FUD_BIKE_Receipt_$_receiptRef.png';
      final savedFile = File('${targetDir.path}/$fileName');
      try {
        await savedFile.writeAsBytes(pngBytes, flush: true);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Receipt saved as $fileName')),
          );
        }
      } catch (_) {
        // Scoped-storage fallback: save to temp and open native Save/Share sheet
        final tempDir = await getTemporaryDirectory();
        final tempFile = File('${tempDir.path}/$fileName');
        await tempFile.writeAsBytes(pngBytes, flush: true);
        await Share.shareXFiles(
          [XFile(tempFile.path, mimeType: 'image/png', name: fileName)],
          text: 'FUD BIKE Official Transport Receipt — $_receiptRef',
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCancelled = trip.status == TripStatus.cancelled;
    final isWallet = trip.paymentMethod == PaymentMethod.wallet;
    final heroKobo = isCancelled
        ? 0
        : (isBikerView && isWallet ? trip.bikerNetWalletKobo : trip.fareKobo);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: FudColors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Capturable Bank-style Receipt Paper Card (3x PNG export)
            RepaintBoundary(
              key: _receiptCardKey,
              child: Container(
                decoration: BoxDecoration(
                  color: FudColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: FudColors.outlineVariant),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 16,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Branded Forest-Green Bank Header
                    Container(
                      color: const Color(0xFF083A18),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.asset(
                              'assets/images/fud_logo.png',
                              package: 'fud_core',
                              width: 38,
                              height: 38,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                width: 38,
                                height: 38,
                                color: FudColors.accent,
                                child: const Icon(
                                  Icons.two_wheeler,
                                  size: 22,
                                  color: FudColors.onAccent,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'FUD BIKE',
                                  style: FudTypography.titleMd(color: Colors.white),
                                ),
                                Text(
                                  'Official Transport Receipt',
                                  style: FudTypography.bodySm(
                                    color: Colors.white.withValues(alpha: 0.78),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: isCancelled
                                  ? Colors.white.withValues(alpha: 0.14)
                                  : const Color(0xFF16A34A),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              isCancelled ? 'CANCELLED' : 'SUCCESSFUL',
                              style: FudTypography.labelSm(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Hero Amount Section
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                      child: Column(
                        children: [
                          Text(
                            isBikerView
                                ? (isWallet ? 'NET PAYOUT SETTLED' : 'CASH FARE COLLECTED')
                                : 'TOTAL FARE PAID',
                            style: FudTypography.labelSm(color: FudColors.onSurfaceVariant),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _formatBankNaira(heroKobo),
                            style: FudTypography.headlineMd(
                              color: isCancelled
                                  ? FudColors.onSurfaceVariant
                                  : FudColors.primaryDark,
                            ).copyWith(fontSize: 30),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: FudColors.background,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: FudColors.outlineVariant),
                            ),
                            child: Text(
                              isWallet ? 'Paid via Campus Wallet' : 'Paid via Cash',
                              style: FudTypography.labelSm(color: FudColors.onSurface),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Perforated Dashed Line (Bank Receipt Cut)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: _DashedReceiptDivider(),
                    ),

                    // Structured Ledger Details
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          _BankRow(
                            label: 'Transaction Ref',
                            value: _receiptRef,
                            copyable: true,
                          ),
                          _BankRow(
                            label: 'Date & Time',
                            value: _formatDateTime(trip.completedAt ?? trip.createdAt),
                          ),
                          _BankRow(label: 'Pickup', value: trip.pickupLabel),
                          _BankRow(label: 'Destination', value: trip.dropoffLabel),
                          if (isBikerView)
                            _BankRow(
                              label: 'Passenger',
                              value: trip.studentName ??
                                  trip.student?.fullName ??
                                  'Verified FUD Student',
                            )
                          else ...[
                            _BankRow(
                              label: 'Verified Rider',
                              value: trip.bikerName ?? 'Verified FUD Biker',
                            ),
                            _BankRow(
                              label: 'Bike Plate No.',
                              value: trip.bikerPlate ?? '—',
                            ),
                          ],
                          _BankRow(
                            label: 'Est. Duration',
                            value: '${trip.estMinutes} min',
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: _DashedReceiptDivider(),
                          ),
                          _BankRow(
                            label: 'Fixed Route Fare',
                            value: _formatBankNaira(isCancelled ? 0 : trip.fareKobo),
                          ),
                          if (isBikerView) ...[
                            _BankRow(
                              label: 'Campus App Fee',
                              value:
                                  isCancelled ? '₦0.00' : '-${_formatBankNaira(trip.appFeeKobo)}',
                              valueColor: FudColors.danger,
                            ),
                            _BankRow(
                              label: isWallet ? 'Net Credited' : 'Cash Kept (Fee from Wallet)',
                              value: _formatBankNaira(
                                isCancelled
                                    ? 0
                                    : (isWallet ? trip.bikerNetWalletKobo : trip.fareKobo),
                              ),
                              bold: true,
                              valueColor: FudColors.primary,
                            ),
                          ] else ...[
                            const _BankRow(
                              label: 'Student Surcharge',
                              value: '₦0.00',
                              valueColor: FudColors.success,
                            ),
                            _BankRow(
                              label: 'Total Paid',
                              value: _formatBankNaira(isCancelled ? 0 : trip.fareKobo),
                              bold: true,
                              valueColor: FudColors.primary,
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Official Footer Seal
                    Container(
                      color: FudColors.background,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.verified_user_outlined,
                            size: 14,
                            color: FudColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Federal University Dutse • Verified Campus Mobility',
                            style: FudTypography.bodySm(color: FudColors.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _exporting ? null : _downloadReceiptImage,
                    icon: const Icon(Icons.download_rounded, size: 17),
                    label: const Text('Download'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _exporting ? null : _shareReceiptImage,
                    style: FilledButton.styleFrom(
                      backgroundColor: FudColors.primary,
                      foregroundColor: FudColors.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(FudTheme.radiusMd),
                      ),
                    ),
                    icon: const Icon(Icons.share_rounded, size: 17),
                    label: Text(_exporting ? 'Preparing...' : 'Share Receipt'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Close',
                style: FudTypography.labelSm(color: FudColors.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BankRow extends StatelessWidget {
  const _BankRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.copyable = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool bold;
  final bool copyable;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: bold ? FudTypography.labelMd() : FudTypography.bodySm(),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: GestureDetector(
              onTap: !copyable
                  ? null
                  : () {
                      Clipboard.setData(ClipboardData(text: value));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Copied $value')),
                      );
                    },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: Text(
                      value,
                      textAlign: TextAlign.right,
                      style: (bold ? FudTypography.labelLg() : FudTypography.labelMd()).copyWith(
                        color: valueColor ?? FudColors.onSurface,
                      ),
                    ),
                  ),
                  if (copyable) ...[
                    const SizedBox(width: 4),
                    const Icon(Icons.copy, size: 13, color: FudColors.primary),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedReceiptDivider extends StatelessWidget {
  const _DashedReceiptDivider();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final dashCount = (constraints.maxWidth / 9).floor().clamp(1, 80);
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            dashCount,
            (_) => const SizedBox(
              width: 5,
              height: 1.2,
              child: DecoratedBox(
                decoration: BoxDecoration(color: FudColors.outlineVariant),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Bank / Fintech-style full transaction receipt for Wallet / Ledger entries
/// (Top-Ups, Ride Payments, Biker Payouts, App Fees) with PNG Download & Share.
class FudWalletReceiptSheet extends StatefulWidget {
  const FudWalletReceiptSheet({
    super.key,
    required this.transaction,
    required this.categoryLabel,
    this.isBiker = false,
  });

  final WalletTransaction transaction;
  final String categoryLabel;
  final bool isBiker;

  @override
  State<FudWalletReceiptSheet> createState() => _FudWalletReceiptSheetState();
}

class _FudWalletReceiptSheetState extends State<FudWalletReceiptSheet> {
  final GlobalKey _receiptCardKey = GlobalKey();
  bool _exporting = false;

  WalletTransaction get tx => widget.transaction;

  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final hour12 = local.hour == 0 ? 12 : (local.hour > 12 ? local.hour - 12 : local.hour);
    final amPm = local.hour >= 12 ? 'PM' : 'AM';
    final min = local.minute.toString().padLeft(2, '0');
    return '${local.day.toString().padLeft(2, '0')} ${months[local.month - 1]} ${local.year} · $hour12:$min $amPm';
  }

  String _formatBankNaira(int kobo, {bool showSign = false}) {
    final isNeg = kobo < 0;
    final abs = kobo.abs();
    final naira = abs ~/ 100;
    final rem = (abs % 100).toString().padLeft(2, '0');
    final nairaStr = naira.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]},',
        );
    final sign = isNeg ? '-' : (showSign && kobo > 0 ? '+' : '');
    return '$sign₦$nairaStr.$rem';
  }

  String get _safeFileRef {
    final cleaned = tx.reference.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
    return cleaned.isEmpty ? 'TXN' : cleaned;
  }

  String _plainTextReceipt() {
    final isCredit = tx.amountKobo >= 0;
    return [
      'FUD BIKE — OFFICIAL TRANSACTION RECEIPT',
      'Federal University Dutse',
      '---------------------------------------',
      'Type: ${isCredit ? 'CREDIT' : 'DEBIT'} (${widget.categoryLabel})',
      'Amount: ${_formatBankNaira(tx.amountKobo, showSign: true)}',
      'Reference: ${tx.reference}',
      'Date: ${_formatDateTime(tx.createdAt)}',
      'Description: ${tx.description ?? widget.categoryLabel}',
      if (tx.tripId != null) 'Trip ID: ${tx.tripId}',
      'Account: ${widget.isBiker ? 'Biker Fee & Earnings Wallet' : 'Student Campus Wallet'}',
      'Status: SETTLED',
    ].join('\n');
  }

  Future<Uint8List?> _captureReceiptPng() async {
    final boundary =
        _receiptCardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: 3.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  }

  Future<void> _shareReceiptImage() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final pngBytes = await _captureReceiptPng();
      if (pngBytes == null || kIsWeb) {
        await Share.share(_plainTextReceipt(), subject: 'FUD BIKE Receipt ${tx.reference}');
        return;
      }
      final dir = await getTemporaryDirectory();
      final fileName = 'FUD_BIKE_Txn_$_safeFileRef.png';
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(pngBytes, flush: true);
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png', name: fileName)],
        text: 'FUD BIKE Transaction Receipt — ${tx.reference}',
        subject: 'FUD BIKE Receipt ${tx.reference}',
      );
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: _plainTextReceipt()));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaction receipt copied to clipboard.')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _downloadReceiptImage() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final pngBytes = await _captureReceiptPng();
      if (pngBytes == null || kIsWeb) {
        await Clipboard.setData(ClipboardData(text: _plainTextReceipt()));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Transaction receipt copied to clipboard.')),
          );
        }
        return;
      }

      Directory? targetDir;
      if (Platform.isAndroid) {
        final downloads = Directory('/storage/emulated/0/Download');
        if (await downloads.exists()) {
          targetDir = downloads;
        } else {
          targetDir = await getExternalStorageDirectory();
        }
      }
      targetDir ??= await getApplicationDocumentsDirectory();

      final fileName = 'FUD_BIKE_Txn_$_safeFileRef.png';
      final savedFile = File('${targetDir.path}/$fileName');
      try {
        await savedFile.writeAsBytes(pngBytes, flush: true);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Receipt saved as $fileName')),
          );
        }
      } catch (_) {
        final tempDir = await getTemporaryDirectory();
        final tempFile = File('${tempDir.path}/$fileName');
        await tempFile.writeAsBytes(pngBytes, flush: true);
        await Share.shareXFiles(
          [XFile(tempFile.path, mimeType: 'image/png', name: fileName)],
          text: 'FUD BIKE Transaction Receipt — ${tx.reference}',
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCredit = tx.amountKobo >= 0;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: FudColors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            RepaintBoundary(
              key: _receiptCardKey,
              child: Container(
                decoration: BoxDecoration(
                  color: FudColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: FudColors.outlineVariant),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 16,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      color: const Color(0xFF083A18),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.asset(
                              'assets/images/fud_logo.png',
                              package: 'fud_core',
                              width: 38,
                              height: 38,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                width: 38,
                                height: 38,
                                color: FudColors.accent,
                                child: const Icon(
                                  Icons.account_balance_wallet,
                                  size: 20,
                                  color: FudColors.onAccent,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'FUD BIKE',
                                  style: FudTypography.titleMd(color: Colors.white),
                                ),
                                Text(
                                  'Official Transaction Receipt',
                                  style: FudTypography.bodySm(
                                    color: Colors.white.withValues(alpha: 0.78),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: isCredit ? const Color(0xFF16A34A) : FudColors.accent,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              isCredit ? 'CREDIT' : 'DEBIT',
                              style: FudTypography.labelSm(
                                color: isCredit ? Colors.white : FudColors.onAccent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                      child: Column(
                        children: [
                          Text(
                            widget.categoryLabel.toUpperCase(),
                            style: FudTypography.labelSm(color: FudColors.onSurfaceVariant),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _formatBankNaira(tx.amountKobo, showSign: true),
                            style: FudTypography.headlineMd(
                              color: isCredit ? FudColors.primary : FudColors.onSurface,
                            ).copyWith(fontSize: 30),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: FudColors.background,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: FudColors.outlineVariant),
                            ),
                            child: Text(
                              'Settled • Double-Entry Ledger',
                              style: FudTypography.labelSm(color: FudColors.primary),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: _DashedReceiptDivider(),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          _BankRow(
                            label: 'Reference',
                            value: tx.reference,
                            copyable: true,
                          ),
                          _BankRow(
                            label: 'Date & Time',
                            value: _formatDateTime(tx.createdAt),
                          ),
                          _BankRow(
                            label: 'Account',
                            value: widget.isBiker
                                ? 'Biker Fee & Earnings Wallet'
                                : 'Student Campus Wallet',
                          ),
                          _BankRow(
                            label: 'Category',
                            value: widget.categoryLabel,
                          ),
                          _BankRow(
                            label: 'Narration',
                            value: tx.description ?? widget.categoryLabel,
                          ),
                          if (tx.tripId != null)
                            _BankRow(
                              label: 'Trip ID',
                              value: tx.tripId!,
                              copyable: true,
                            ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: _DashedReceiptDivider(),
                          ),
                          _BankRow(
                            label: isCredit ? 'Amount Credited' : 'Amount Debited',
                            value: _formatBankNaira(tx.amountKobo.abs()),
                            bold: true,
                            valueColor: isCredit ? FudColors.primary : FudColors.onSurface,
                          ),
                          const _BankRow(
                            label: 'Transaction Status',
                            value: 'SUCCESSFUL',
                            valueColor: FudColors.success,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      color: FudColors.background,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.verified_user_outlined,
                            size: 14,
                            color: FudColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Federal University Dutse • Verified Campus Ledger',
                            style: FudTypography.bodySm(color: FudColors.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _exporting ? null : _downloadReceiptImage,
                    icon: const Icon(Icons.download_rounded, size: 17),
                    label: const Text('Download'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _exporting ? null : _shareReceiptImage,
                    style: FilledButton.styleFrom(
                      backgroundColor: FudColors.primary,
                      foregroundColor: FudColors.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(FudTheme.radiusMd),
                      ),
                    ),
                    icon: const Icon(Icons.share_rounded, size: 17),
                    label: Text(_exporting ? 'Preparing...' : 'Share Receipt'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Close',
                style: FudTypography.labelSm(color: FudColors.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
