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
