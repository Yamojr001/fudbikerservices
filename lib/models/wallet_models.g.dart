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

DailyEarningsPoint _$DailyEarningsPointFromJson(
  Map<String, dynamic> json,
) => DailyEarningsPoint(
  date: json['date'] as String,
  dayLabel: json['dayLabel'] as String,
  shortLabel: json['shortLabel'] as String,
  walletNetKobo: (json['walletNetKobo'] as num?)?.toInt() ?? 0,
  cashNetKobo: (json['cashNetKobo'] as num?)?.toInt() ?? 0,
  totalNetKobo: (json['totalNetKobo'] as num?)?.toInt() ?? 0,
  appFeesKobo: (json['appFeesKobo'] as num?)?.toInt() ?? 0,
  tripsCount: (json['tripsCount'] as num?)?.toInt() ?? 0,
  isToday: json['isToday'] as bool? ?? false,
);

Map<String, dynamic> _$DailyEarningsPointToJson(
  DailyEarningsPoint instance,
) => <String, dynamic>{
  'date': instance.date,
  'dayLabel': instance.dayLabel,
  'shortLabel': instance.shortLabel,
  'walletNetKobo': instance.walletNetKobo,
  'cashNetKobo': instance.cashNetKobo,
  'totalNetKobo': instance.totalNetKobo,
  'appFeesKobo': instance.appFeesKobo,
  'tripsCount': instance.tripsCount,
  'isToday': instance.isToday,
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
  todayCashEarningsKobo: (json['todayCashEarningsKobo'] as num?)?.toInt(),
  todayTotalEarningsKobo: (json['todayTotalEarningsKobo'] as num?)?.toInt(),
  todayTripsCount: (json['todayTripsCount'] as num?)?.toInt(),
  weekWalletEarningsKobo: (json['weekWalletEarningsKobo'] as num?)?.toInt(),
  weekCashEarningsKobo: (json['weekCashEarningsKobo'] as num?)?.toInt(),
  weekTotalEarningsKobo: (json['weekTotalEarningsKobo'] as num?)?.toInt(),
  weekTripsCount: (json['weekTripsCount'] as num?)?.toInt(),
  weekAppFeesKobo: (json['weekAppFeesKobo'] as num?)?.toInt(),
  todayCashFeeDeductionsCount: (json['todayCashFeeDeductionsCount'] as num?)
      ?.toInt(),
  dailyEarnings:
      (json['dailyEarnings'] as List<dynamic>?)
          ?.map((e) => DailyEarningsPoint.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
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
      'todayCashEarningsKobo': instance.todayCashEarningsKobo,
      'todayTotalEarningsKobo': instance.todayTotalEarningsKobo,
      'todayTripsCount': instance.todayTripsCount,
      'weekWalletEarningsKobo': instance.weekWalletEarningsKobo,
      'weekCashEarningsKobo': instance.weekCashEarningsKobo,
      'weekTotalEarningsKobo': instance.weekTotalEarningsKobo,
      'weekTripsCount': instance.weekTripsCount,
      'weekAppFeesKobo': instance.weekAppFeesKobo,
      'todayCashFeeDeductionsCount': instance.todayCashFeeDeductionsCount,
      'dailyEarnings': instance.dailyEarnings.map((e) => e.toJson()).toList(),
      'transactions': instance.transactions.map((e) => e.toJson()).toList(),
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
