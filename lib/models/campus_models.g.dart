// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'campus_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LatLngPoint _$LatLngPointFromJson(Map<String, dynamic> json) => LatLngPoint(
  lat: (json['lat'] as num).toDouble(),
  lng: (json['lng'] as num).toDouble(),
);

Map<String, dynamic> _$LatLngPointToJson(LatLngPoint instance) =>
    <String, dynamic>{'lat': instance.lat, 'lng': instance.lng};

ZoneRef _$ZoneRefFromJson(Map<String, dynamic> json) => ZoneRef(
  id: json['id'] as String,
  code: json['code'] as String,
  name: json['name'] as String,
);

Map<String, dynamic> _$ZoneRefToJson(ZoneRef instance) => <String, dynamic>{
  'id': instance.id,
  'code': instance.code,
  'name': instance.name,
};

CampusZone _$CampusZoneFromJson(Map<String, dynamic> json) => CampusZone(
  id: json['id'] as String,
  code: json['code'] as String,
  name: json['name'] as String,
  centerLat: (json['centerLat'] as num).toDouble(),
  centerLng: (json['centerLng'] as num).toDouble(),
  radiusMeters: (json['radiusMeters'] as num).toInt(),
  polygon: (json['polygon'] as List<dynamic>?)
      ?.map((e) => LatLngPoint.fromJson(e as Map<String, dynamic>))
      .toList(),
  isActive: json['isActive'] as bool? ?? true,
);

Map<String, dynamic> _$CampusZoneToJson(CampusZone instance) =>
    <String, dynamic>{
      'id': instance.id,
      'code': instance.code,
      'name': instance.name,
      'centerLat': instance.centerLat,
      'centerLng': instance.centerLng,
      'radiusMeters': instance.radiusMeters,
      'polygon': instance.polygon,
      'isActive': instance.isActive,
    };

CampusPlace _$CampusPlaceFromJson(Map<String, dynamic> json) => CampusPlace(
  id: json['id'] as String,
  zoneId: json['zoneId'] as String,
  name: json['name'] as String,
  category: json['category'] as String,
  lat: (json['lat'] as num).toDouble(),
  lng: (json['lng'] as num).toDouble(),
  aliases:
      (json['aliases'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  isQuickPick: json['isQuickPick'] as bool? ?? false,
  isActive: json['isActive'] as bool? ?? true,
  zone: json['zone'] == null
      ? null
      : ZoneRef.fromJson(json['zone'] as Map<String, dynamic>),
);

Map<String, dynamic> _$CampusPlaceToJson(CampusPlace instance) =>
    <String, dynamic>{
      'id': instance.id,
      'zoneId': instance.zoneId,
      'name': instance.name,
      'category': instance.category,
      'lat': instance.lat,
      'lng': instance.lng,
      'aliases': instance.aliases,
      'isQuickPick': instance.isQuickPick,
      'isActive': instance.isActive,
      'zone': instance.zone,
    };

NearestPlaceMatch _$NearestPlaceMatchFromJson(Map<String, dynamic> json) =>
    NearestPlaceMatch(
      place: CampusPlace.fromJson(json['place'] as Map<String, dynamic>),
      distanceMeters: (json['distanceMeters'] as num).toDouble(),
      insideCampusBounds: json['insideCampusBounds'] as bool,
      zone: json['zone'] == null
          ? null
          : CampusZone.fromJson(json['zone'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$NearestPlaceMatchToJson(NearestPlaceMatch instance) =>
    <String, dynamic>{
      'place': instance.place,
      'zone': instance.zone,
      'distanceMeters': instance.distanceMeters,
      'insideCampusBounds': instance.insideCampusBounds,
    };

FareQuote _$FareQuoteFromJson(Map<String, dynamic> json) => FareQuote(
  fareKobo: (json['fareKobo'] as num).toInt(),
  studentTotalKobo: (json['studentTotalKobo'] as num).toInt(),
  appFeeKobo: (json['appFeeKobo'] as num).toInt(),
  bikerNetWalletKobo: (json['bikerNetWalletKobo'] as num).toInt(),
  estMinutes: (json['estMinutes'] as num).toInt(),
  feeModel: json['feeModel'] as String,
  originZone: json['originZone'] == null
      ? null
      : ZoneRef.fromJson(json['originZone'] as Map<String, dynamic>),
  destinationZone: json['destinationZone'] == null
      ? null
      : ZoneRef.fromJson(json['destinationZone'] as Map<String, dynamic>),
);

Map<String, dynamic> _$FareQuoteToJson(FareQuote instance) => <String, dynamic>{
  'fareKobo': instance.fareKobo,
  'studentTotalKobo': instance.studentTotalKobo,
  'appFeeKobo': instance.appFeeKobo,
  'bikerNetWalletKobo': instance.bikerNetWalletKobo,
  'estMinutes': instance.estMinutes,
  'feeModel': instance.feeModel,
  'originZone': instance.originZone,
  'destinationZone': instance.destinationZone,
};

NearbyBikeMarker _$NearbyBikeMarkerFromJson(Map<String, dynamic> json) =>
    NearbyBikeMarker(
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      headingDeg: (json['headingDeg'] as num).toDouble(),
      motionState: json['motionState'] as String,
      distanceMeters: (json['distanceMeters'] as num).toInt(),
    );

Map<String, dynamic> _$NearbyBikeMarkerToJson(NearbyBikeMarker instance) =>
    <String, dynamic>{
      'lat': instance.lat,
      'lng': instance.lng,
      'headingDeg': instance.headingDeg,
      'motionState': instance.motionState,
      'distanceMeters': instance.distanceMeters,
    };

DemandZone _$DemandZoneFromJson(Map<String, dynamic> json) => DemandZone(
  zoneId: json['zoneId'] as String,
  code: json['code'] as String,
  name: json['name'] as String,
  lat: (json['lat'] as num).toDouble(),
  lng: (json['lng'] as num).toDouble(),
  ridesLastHour: (json['ridesLastHour'] as num).toInt(),
  demandLevel: json['demandLevel'] as String,
);

Map<String, dynamic> _$DemandZoneToJson(DemandZone instance) =>
    <String, dynamic>{
      'zoneId': instance.zoneId,
      'code': instance.code,
      'name': instance.name,
      'lat': instance.lat,
      'lng': instance.lng,
      'ridesLastHour': instance.ridesLastHour,
      'demandLevel': instance.demandLevel,
    };
