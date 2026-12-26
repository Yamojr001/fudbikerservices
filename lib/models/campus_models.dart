import 'package:json_annotation/json_annotation.dart';

part 'campus_models.g.dart';

@JsonSerializable()
class LatLngPoint {
  const LatLngPoint({required this.lat, required this.lng});

  final double lat;
  final double lng;

  factory LatLngPoint.fromJson(Map<String, dynamic> json) => _$LatLngPointFromJson(json);
  Map<String, dynamic> toJson() => _$LatLngPointToJson(this);
}

@JsonSerializable()
class ZoneRef {
  const ZoneRef({
    required this.id,
    required this.code,
    required this.name,
  });

  final String id;
  final String code;
  final String name;

  factory ZoneRef.fromJson(Map<String, dynamic> json) => _$ZoneRefFromJson(json);
  Map<String, dynamic> toJson() => _$ZoneRefToJson(this);
}

@JsonSerializable()
class CampusZone {
  const CampusZone({
    required this.id,
    required this.code,
    required this.name,
    required this.centerLat,
    required this.centerLng,
    required this.radiusMeters,
    this.polygon,
    this.isActive = true,
  });

  final String id;
  final String code;
  final String name;
  final double centerLat;
  final double centerLng;
  final int radiusMeters;
  final List<LatLngPoint>? polygon;
  final bool isActive;

  factory CampusZone.fromJson(Map<String, dynamic> json) => _$CampusZoneFromJson(json);
  Map<String, dynamic> toJson() => _$CampusZoneToJson(this);
}

@JsonSerializable()
class CampusPlace {
  const CampusPlace({
    required this.id,
    required this.zoneId,
    required this.name,
    required this.category,
    required this.lat,
    required this.lng,
    this.aliases = const [],
    this.isQuickPick = false,
    this.isActive = true,
    this.zone,
  });

  final String id;
  final String zoneId;
  final String name;
  final String category;
  final double lat;
  final double lng;
  final List<String> aliases;
  final bool isQuickPick;
  final bool isActive;
  final ZoneRef? zone;

  factory CampusPlace.fromJson(Map<String, dynamic> json) => _$CampusPlaceFromJson(json);
  Map<String, dynamic> toJson() => _$CampusPlaceToJson(this);
}

@JsonSerializable()
class NearestPlaceMatch {
  const NearestPlaceMatch({
    required this.place,
    required this.distanceMeters,
    required this.insideCampusBounds,
    this.zone,
  });

  final CampusPlace place;
  final CampusZone? zone;
  final double distanceMeters;
  final bool insideCampusBounds;

  factory NearestPlaceMatch.fromJson(Map<String, dynamic> json) =>
      _$NearestPlaceMatchFromJson(json);
  Map<String, dynamic> toJson() => _$NearestPlaceMatchToJson(this);
}

@JsonSerializable()
class FareQuote {
  const FareQuote({
    required this.fareKobo,
    required this.studentTotalKobo,
    required this.appFeeKobo,
    required this.bikerNetWalletKobo,
    required this.estMinutes,
    required this.feeModel,
    this.originZone,
    this.destinationZone,
  });

  final int fareKobo;
  final int studentTotalKobo;
  final int appFeeKobo;
  final int bikerNetWalletKobo;
  final int estMinutes;
  final String feeModel;
  final ZoneRef? originZone;
  final ZoneRef? destinationZone;

  factory FareQuote.fromJson(Map<String, dynamic> json) => _$FareQuoteFromJson(json);
  Map<String, dynamic> toJson() => _$FareQuoteToJson(this);
}

@JsonSerializable()
class NearbyBikeMarker {
  const NearbyBikeMarker({
    required this.lat,
    required this.lng,
    required this.headingDeg,
    required this.motionState,
    required this.distanceMeters,
  });

  final double lat;
  final double lng;
  final double headingDeg;
  final String motionState;
  final int distanceMeters;

  factory NearbyBikeMarker.fromJson(Map<String, dynamic> json) =>
      _$NearbyBikeMarkerFromJson(json);
  Map<String, dynamic> toJson() => _$NearbyBikeMarkerToJson(this);
}

@JsonSerializable()
class DemandZone {
  const DemandZone({
    required this.zoneId,
    required this.code,
    required this.name,
    required this.lat,
    required this.lng,
    required this.ridesLastHour,
    required this.demandLevel,
  });

  final String zoneId;
  final String code;
  final String name;
  final double lat;
  final double lng;
  final int ridesLastHour;
  final String demandLevel;

  factory DemandZone.fromJson(Map<String, dynamic> json) => _$DemandZoneFromJson(json);
  Map<String, dynamic> toJson() => _$DemandZoneToJson(this);
}

/// Candidate campus rider shown to a passenger after choosing Pickup and Destination.
/// Includes both immediately AVAILABLE riders and FINISHING_SOON riders dropping off nearby.
class CandidateRider {
  const CandidateRider({
    required this.bikerId,
    required this.fullName,
    this.vehicleType = 'MOTORCYCLE',
    required this.plateNumber,
    required this.ratingAvg,
    required this.completedTripsCount,
    required this.lat,
    required this.lng,
    required this.headingDeg,
    required this.speedMps,
    required this.motionState,
    required this.distanceMeters,
    required this.etaMinutes,
    required this.availabilityStatus,
    this.securityBadgeNo,
    this.finishingDropoffLabel,
  });

  final String bikerId;
  final String fullName;
  final String vehicleType; // 'MOTORCYCLE' or 'TRICYCLE'
  final String plateNumber;
  final String? securityBadgeNo;
  final double ratingAvg;
  final int completedTripsCount;
  final double lat;
  final double lng;
  final double headingDeg;
  final double speedMps;
  final String motionState;
  final int distanceMeters;
  final int etaMinutes;
  final String availabilityStatus; // 'AVAILABLE' or 'FINISHING_SOON'
  final String? finishingDropoffLabel;

  bool get isFinishingSoon => availabilityStatus == 'FINISHING_SOON';

  factory CandidateRider.fromJson(Map<String, dynamic> json) => CandidateRider(
        bikerId: json['bikerId'] as String,
        fullName: (json['fullName'] as String?) ?? 'Verified Biker',
        vehicleType: (json['vehicleType'] as String?) ?? 'MOTORCYCLE',
        plateNumber: (json['plateNumber'] as String?) ?? 'FUD',
        securityBadgeNo: json['securityBadgeNo'] as String?,
        ratingAvg: (json['ratingAvg'] as num?)?.toDouble() ?? 5.0,
        completedTripsCount: (json['completedTripsCount'] as num?)?.toInt() ?? 0,
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
        headingDeg: (json['headingDeg'] as num?)?.toDouble() ?? 0.0,
        speedMps: (json['speedMps'] as num?)?.toDouble() ?? 0.0,
        motionState: (json['motionState'] as String?) ?? 'STATIONARY',
        distanceMeters: (json['distanceMeters'] as num?)?.toInt() ?? 0,
        etaMinutes: (json['etaMinutes'] as num?)?.toInt() ?? 3,
        availabilityStatus: (json['availabilityStatus'] as String?) ?? 'AVAILABLE',
        finishingDropoffLabel: json['finishingDropoffLabel'] as String?,
      );
}
