import 'package:json_annotation/json_annotation.dart';

part 'wallet_models.g.dart';

@JsonSerializable()
class WalletTransaction {
  const WalletTransaction({
    required this.id,
    required this.journalId,
    required this.reference,
    required this.type,
    required this.amountKobo,
    required this.direction,
    required this.createdAt,
    this.tripId,
    this.description,
  });

  final String id;
  final String journalId;
  final String reference;
  final String type;
  final String? tripId;
  final String? description;
  final int amountKobo;
  final String direction;
  final DateTime createdAt;

  factory WalletTransaction.fromJson(Map<String, dynamic> json) =>
      _$WalletTransactionFromJson(json);
  Map<String, dynamic> toJson() => _$WalletTransactionToJson(this);
}

@JsonSerializable()
class DailyEarningsPoint {
  const DailyEarningsPoint({
    required this.date,
    required this.dayLabel,
    required this.shortLabel,
    required this.walletNetKobo,
    required this.cashNetKobo,
    required this.totalNetKobo,
    required this.appFeesKobo,
    required this.tripsCount,
    this.isToday = false,
  });

  final String date;
  final String dayLabel;
  final String shortLabel;
  final int walletNetKobo;
  final int cashNetKobo;
  final int totalNetKobo;
  final int appFeesKobo;
  final int tripsCount;
  final bool isToday;

  factory DailyEarningsPoint.fromJson(Map<String, dynamic> json) =>
      _$DailyEarningsPointFromJson(json);
  Map<String, dynamic> toJson() => _$DailyEarningsPointToJson(this);
}

@JsonSerializable()
class WalletSummary {
  const WalletSummary({
    required this.accountId,
    required this.accountType,
    required this.balanceKobo,
    required this.minOnlineBalanceKobo,
    required this.canGoOnlineByWallet,
    required this.appFeePerRideKobo,
    this.todayWalletEarningsKobo,
    this.todayCashEarningsKobo,
    this.todayTotalEarningsKobo,
    this.todayTripsCount,
    this.weekWalletEarningsKobo,
    this.weekCashEarningsKobo,
    this.weekTotalEarningsKobo,
    this.weekTripsCount,
    this.weekAppFeesKobo,
    this.todayCashFeeDeductionsCount,
    this.dailyEarnings = const [],
    this.transactions = const [],
  });

  final String accountId;
  final String accountType;
  final int balanceKobo;
  final int minOnlineBalanceKobo;
  final bool canGoOnlineByWallet;
  final int appFeePerRideKobo;
  final int? todayWalletEarningsKobo;
  final int? todayCashEarningsKobo;
  final int? todayTotalEarningsKobo;
  final int? todayTripsCount;
  final int? weekWalletEarningsKobo;
  final int? weekCashEarningsKobo;
  final int? weekTotalEarningsKobo;
  final int? weekTripsCount;
  final int? weekAppFeesKobo;
  final int? todayCashFeeDeductionsCount;
  final List<DailyEarningsPoint> dailyEarnings;
  final List<WalletTransaction> transactions;

  factory WalletSummary.fromJson(Map<String, dynamic> json) => _$WalletSummaryFromJson(json);
  Map<String, dynamic> toJson() => _$WalletSummaryToJson(this);
}

@JsonSerializable()
class TopUpInitResponse {
  const TopUpInitResponse({
    required this.reference,
    required this.amountKobo,
    required this.provider,
    required this.authorizationUrl,
    this.accessCode,
  });

  final String reference;
  final int amountKobo;
  final String provider;
  final String authorizationUrl;
  final String? accessCode;

  factory TopUpInitResponse.fromJson(Map<String, dynamic> json) =>
      _$TopUpInitResponseFromJson(json);
  Map<String, dynamic> toJson() => _$TopUpInitResponseToJson(this);
}

class WalletTransactionsPageData {
  const WalletTransactionsPageData({
    required this.accountId,
    required this.accountType,
    required this.balanceKobo,
    required this.totalCreditsKobo,
    required this.totalDebitsKobo,
    required this.totalCount,
    this.transactions = const [],
  });

  final String accountId;
  final String accountType;
  final int balanceKobo;
  final int totalCreditsKobo;
  final int totalDebitsKobo;
  final int totalCount;
  final List<WalletTransaction> transactions;

  factory WalletTransactionsPageData.fromJson(Map<String, dynamic> json) =>
      WalletTransactionsPageData(
        accountId: json['accountId'] as String,
        accountType: json['accountType'] as String,
        balanceKobo: (json['balanceKobo'] as num).toInt(),
        totalCreditsKobo: (json['totalCreditsKobo'] as num?)?.toInt() ?? 0,
        totalDebitsKobo: (json['totalDebitsKobo'] as num?)?.toInt() ?? 0,
        totalCount: (json['totalCount'] as num?)?.toInt() ?? 0,
        transactions: (json['transactions'] as List<dynamic>?)
                ?.map((e) => WalletTransaction.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
      );
}
