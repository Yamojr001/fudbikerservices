// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'trip_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LiveBikerLocation _$LiveBikerLocationFromJson(Map<String, dynamic> json) =>
    LiveBikerLocation(
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      headingDeg: (json['headingDeg'] as num).toDouble(),
      speedMps: (json['speedMps'] as num).toDouble(),
      motionState: json['motionState'] as String,
      etaMinutes: (json['etaMinutes'] as num?)?.toInt(),
      lastSeenAt: json['lastSeenAt'] == null
          ? null
          : DateTime.parse(json['lastSeenAt'] as String),
    );

Map<String, dynamic> _$LiveBikerLocationToJson(LiveBikerLocation instance) =>
    <String, dynamic>{
      'lat': instance.lat,
      'lng': instance.lng,
      'headingDeg': instance.headingDeg,
      'speedMps': instance.speedMps,
      'motionState': instance.motionState,
      'etaMinutes': instance.etaMinutes,
      'lastSeenAt': instance.lastSeenAt?.toIso8601String(),
    };

TripParticipantStudent _$TripParticipantStudentFromJson(
  Map<String, dynamic> json,
) => TripParticipantStudent(
  id: json['id'] as String,
  fullName: json['fullName'] as String?,
  phone: json['phone'] as String?,
  faculty: json['faculty'] as String?,
  verified: json['verified'] as bool? ?? false,
);

Map<String, dynamic> _$TripParticipantStudentToJson(
  TripParticipantStudent instance,
) => <String, dynamic>{
  'id': instance.id,
  'fullName': instance.fullName,
  'phone': instance.phone,
  'faculty': instance.faculty,
  'verified': instance.verified,
};

TripParticipantBiker _$TripParticipantBikerFromJson(
  Map<String, dynamic> json,
) => TripParticipantBiker(
  id: json['id'] as String,
  fullName: json['fullName'] as String?,
  phone: json['phone'] as String?,
  plateNumber: json['plateNumber'] as String?,
  securityBadgeNo: json['securityBadgeNo'] as String?,
  ratingAvg: (json['ratingAvg'] as num?)?.toDouble() ?? 5.0,
  completedTripsCount: (json['completedTripsCount'] as num?)?.toInt() ?? 0,
  verified: json['verified'] as bool? ?? false,
  liveLocation: json['liveLocation'] == null
      ? null
      : LiveBikerLocation.fromJson(
          json['liveLocation'] as Map<String, dynamic>,
        ),
);

Map<String, dynamic> _$TripParticipantBikerToJson(
  TripParticipantBiker instance,
) => <String, dynamic>{
  'id': instance.id,
  'fullName': instance.fullName,
  'phone': instance.phone,
  'plateNumber': instance.plateNumber,
  'securityBadgeNo': instance.securityBadgeNo,
  'ratingAvg': instance.ratingAvg,
  'completedTripsCount': instance.completedTripsCount,
  'verified': instance.verified,
  'liveLocation': instance.liveLocation,
};

MotionTrailPoint _$MotionTrailPointFromJson(Map<String, dynamic> json) =>
    MotionTrailPoint(
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      headingDeg: (json['headingDeg'] as num).toDouble(),
      speedMps: (json['speedMps'] as num).toDouble(),
      motionState: json['motionState'] as String,
      recordedAt: DateTime.parse(json['recordedAt'] as String),
    );

Map<String, dynamic> _$MotionTrailPointToJson(MotionTrailPoint instance) =>
    <String, dynamic>{
      'lat': instance.lat,
      'lng': instance.lng,
      'headingDeg': instance.headingDeg,
      'speedMps': instance.speedMps,
      'motionState': instance.motionState,
      'recordedAt': instance.recordedAt.toIso8601String(),
    };

TripModel _$TripModelFromJson(Map<String, dynamic> json) => TripModel(
  id: json['id'] as String,
  status: $enumDecode(_$TripStatusEnumMap, json['status']),
  pickupLabel: json['pickupLabel'] as String,
  pickupLat: (json['pickupLat'] as num).toDouble(),
  pickupLng: (json['pickupLng'] as num).toDouble(),
  dropoffLabel: json['dropoffLabel'] as String,
  dropoffLat: (json['dropoffLat'] as num).toDouble(),
  dropoffLng: (json['dropoffLng'] as num).toDouble(),
  originZoneId: json['originZoneId'] as String,
  destinationZoneId: json['destinationZoneId'] as String,
  fareKobo: (json['fareKobo'] as num).toInt(),
  appFeeKobo: (json['appFeeKobo'] as num).toInt(),
  bikerNetWalletKobo: (json['bikerNetWalletKobo'] as num).toInt(),
  estMinutes: (json['estMinutes'] as num).toInt(),
  paymentMethod: $enumDecode(_$PaymentMethodEnumMap, json['paymentMethod']),
  vehicleType:
      $enumDecodeNullable(_$VehicleTypeEnumMap, json['vehicleType']) ??
      VehicleType.motorcycle,
  createdAt: DateTime.parse(json['createdAt'] as String),
  pinCode: json['pinCode'] as String?,
  shareToken: json['shareToken'] as String?,
  student: json['student'] == null
      ? null
      : TripParticipantStudent.fromJson(
          json['student'] as Map<String, dynamic>,
        ),
  studentName: json['studentName'] as String?,
  biker: json['biker'] == null
      ? null
      : TripParticipantBiker.fromJson(json['biker'] as Map<String, dynamic>),
  bikerName: json['bikerName'] as String?,
  bikerPlate: json['bikerPlate'] as String?,
  motionTrail:
      (json['motionTrail'] as List<dynamic>?)
          ?.map((e) => MotionTrailPoint.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  matchedAt: json['matchedAt'] == null
      ? null
      : DateTime.parse(json['matchedAt'] as String),
  arrivedAt: json['arrivedAt'] == null
      ? null
      : DateTime.parse(json['arrivedAt'] as String),
  pinVerifiedAt: json['pinVerifiedAt'] == null
      ? null
      : DateTime.parse(json['pinVerifiedAt'] as String),
  startedAt: json['startedAt'] == null
      ? null
      : DateTime.parse(json['startedAt'] as String),
  completedAt: json['completedAt'] == null
      ? null
      : DateTime.parse(json['completedAt'] as String),
  cancelledAt: json['cancelledAt'] == null
      ? null
      : DateTime.parse(json['cancelledAt'] as String),
  cancelReason: json['cancelReason'] as String?,
  studentRating: (json['studentRating'] as num?)?.toInt(),
  bikerRating: (json['bikerRating'] as num?)?.toInt(),
);

Map<String, dynamic> _$TripModelToJson(TripModel instance) => <String, dynamic>{
  'id': instance.id,
  'status': _$TripStatusEnumMap[instance.status]!,
  'pickupLabel': instance.pickupLabel,
  'pickupLat': instance.pickupLat,
  'pickupLng': instance.pickupLng,
  'dropoffLabel': instance.dropoffLabel,
  'dropoffLat': instance.dropoffLat,
  'dropoffLng': instance.dropoffLng,
  'originZoneId': instance.originZoneId,
  'destinationZoneId': instance.destinationZoneId,
  'fareKobo': instance.fareKobo,
  'appFeeKobo': instance.appFeeKobo,
  'bikerNetWalletKobo': instance.bikerNetWalletKobo,
  'estMinutes': instance.estMinutes,
  'paymentMethod': _$PaymentMethodEnumMap[instance.paymentMethod]!,
  'vehicleType': _$VehicleTypeEnumMap[instance.vehicleType]!,
  'pinCode': instance.pinCode,
  'shareToken': instance.shareToken,
  'student': instance.student,
  'studentName': instance.studentName,
  'biker': instance.biker,
  'bikerName': instance.bikerName,
  'bikerPlate': instance.bikerPlate,
  'motionTrail': instance.motionTrail,
  'matchedAt': instance.matchedAt?.toIso8601String(),
  'arrivedAt': instance.arrivedAt?.toIso8601String(),
  'pinVerifiedAt': instance.pinVerifiedAt?.toIso8601String(),
  'startedAt': instance.startedAt?.toIso8601String(),
  'completedAt': instance.completedAt?.toIso8601String(),
  'cancelledAt': instance.cancelledAt?.toIso8601String(),
  'cancelReason': instance.cancelReason,
  'studentRating': instance.studentRating,
  'bikerRating': instance.bikerRating,
  'createdAt': instance.createdAt.toIso8601String(),
};

const _$TripStatusEnumMap = {
  TripStatus.requested: 'REQUESTED',
  TripStatus.matching: 'MATCHING',
  TripStatus.assigned: 'ASSIGNED',
  TripStatus.arrived: 'ARRIVED',
  TripStatus.inProgress: 'IN_PROGRESS',
  TripStatus.completed: 'COMPLETED',
  TripStatus.cancelled: 'CANCELLED',
};

const _$PaymentMethodEnumMap = {
  PaymentMethod.wallet: 'WALLET',
  PaymentMethod.cash: 'CASH',
};

const _$VehicleTypeEnumMap = {
  VehicleType.motorcycle: 'MOTORCYCLE',
  VehicleType.tricycle: 'TRICYCLE',
};

IncomingTripOffer _$IncomingTripOfferFromJson(Map<String, dynamic> json) =>
    IncomingTripOffer(
      tripId: json['tripId'] as String,
      pickupLabel: json['pickupLabel'] as String,
      dropoffLabel: json['dropoffLabel'] as String,
      pickupLat: (json['pickupLat'] as num).toDouble(),
      pickupLng: (json['pickupLng'] as num).toDouble(),
      pickupDistanceMeters: (json['pickupDistanceMeters'] as num).toInt(),
      fareKobo: (json['fareKobo'] as num).toInt(),
      appFeeKobo: (json['appFeeKobo'] as num).toInt(),
      bikerNetWalletKobo: (json['bikerNetWalletKobo'] as num).toInt(),
      paymentMethod: $enumDecode(_$PaymentMethodEnumMap, json['paymentMethod']),
      vehicleType:
          $enumDecodeNullable(_$VehicleTypeEnumMap, json['vehicleType']) ??
          VehicleType.motorcycle,
      offerExpiresInSeconds: (json['offerExpiresInSeconds'] as num).toInt(),
    );

Map<String, dynamic> _$IncomingTripOfferToJson(IncomingTripOffer instance) =>
    <String, dynamic>{
      'tripId': instance.tripId,
      'pickupLabel': instance.pickupLabel,
      'dropoffLabel': instance.dropoffLabel,
      'pickupLat': instance.pickupLat,
      'pickupLng': instance.pickupLng,
      'pickupDistanceMeters': instance.pickupDistanceMeters,
      'fareKobo': instance.fareKobo,
      'appFeeKobo': instance.appFeeKobo,
      'bikerNetWalletKobo': instance.bikerNetWalletKobo,
      'paymentMethod': _$PaymentMethodEnumMap[instance.paymentMethod]!,
      'vehicleType': _$VehicleTypeEnumMap[instance.vehicleType]!,
      'offerExpiresInSeconds': instance.offerExpiresInSeconds,
    };
