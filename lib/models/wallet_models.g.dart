// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wallet_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WalletTransaction _$WalletTransactionFromJson(Map<String, dynamic> json) =>
    WalletTransaction(
      id: json['id'] as String,
      journalId: json['journalId'] as String,
      reference: json['reference'] as String,
      type: json['type'] as String,
      amountKobo: (json['amountKobo'] as num).toInt(),
      direction: json['direction'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      tripId: json['tripId'] as String?,
      description: json['description'] as String?,
    );

Map<String, dynamic> _$WalletTransactionToJson(WalletTransaction instance) =>
    <String, dynamic>{
      'id': instance.id,
      'journalId': instance.journalId,
      'reference': instance.reference,
      'type': instance.type,
      'tripId': instance.tripId,
      'description': instance.description,
      'amountKobo': instance.amountKobo,
      'direction': instance.direction,
      'createdAt': instance.createdAt.toIso8601String(),
    };

WalletSummary _$WalletSummaryFromJson(
  Map<String, dynamic> json,
) => WalletSummary(
  accountId: json['accountId'] as String,
  accountType: json['accountType'] as String,
  balanceKobo: (json['balanceKobo'] as num).toInt(),
  minOnlineBalanceKobo: (json['minOnlineBalanceKobo'] as num).toInt(),
  canGoOnlineByWallet: json['canGoOnlineByWallet'] as bool,
  appFeePerRideKobo: (json['appFeePerRideKobo'] as num).toInt(),
  todayWalletEarningsKobo: (json['todayWalletEarningsKobo'] as num?)?.toInt(),
  weekWalletEarningsKobo: (json['weekWalletEarningsKobo'] as num?)?.toInt(),
  todayCashFeeDeductionsCount: (json['todayCashFeeDeductionsCount'] as num?)
      ?.toInt(),
  transactions:
      (json['transactions'] as List<dynamic>?)
          ?.map((e) => WalletTransaction.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Map<String, dynamic> _$WalletSummaryToJson(WalletSummary instance) =>
    <String, dynamic>{
      'accountId': instance.accountId,
      'accountType': instance.accountType,
      'balanceKobo': instance.balanceKobo,
      'minOnlineBalanceKobo': instance.minOnlineBalanceKobo,
      'canGoOnlineByWallet': instance.canGoOnlineByWallet,
      'appFeePerRideKobo': instance.appFeePerRideKobo,
      'todayWalletEarningsKobo': instance.todayWalletEarningsKobo,
      'weekWalletEarningsKobo': instance.weekWalletEarningsKobo,
      'todayCashFeeDeductionsCount': instance.todayCashFeeDeductionsCount,
      'transactions': instance.transactions,
    };

TopUpInitResponse _$TopUpInitResponseFromJson(Map<String, dynamic> json) =>
    TopUpInitResponse(
      reference: json['reference'] as String,
      amountKobo: (json['amountKobo'] as num).toInt(),
      provider: json['provider'] as String,
      authorizationUrl: json['authorizationUrl'] as String,
      accessCode: json['accessCode'] as String?,
    );

Map<String, dynamic> _$TopUpInitResponseToJson(TopUpInitResponse instance) =>
    <String, dynamic>{
      'reference': instance.reference,
      'amountKobo': instance.amountKobo,
      'provider': instance.provider,
      'authorizationUrl': instance.authorizationUrl,
      'accessCode': instance.accessCode,
    };
