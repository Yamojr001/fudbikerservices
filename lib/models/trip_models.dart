import 'package:json_annotation/json_annotation.dart';

part 'trip_models.g.dart';

enum TripStatus {
  @JsonValue('REQUESTED')
  requested,
  @JsonValue('MATCHING')
  matching,
  @JsonValue('ASSIGNED')
  assigned,
  @JsonValue('ARRIVED')
  arrived,
  @JsonValue('IN_PROGRESS')
  inProgress,
  @JsonValue('COMPLETED')
  completed,
  @JsonValue('CANCELLED')
  cancelled,
}

enum PaymentMethod {
  @JsonValue('WALLET')
  wallet,
  @JsonValue('CASH')
  cash,
}

enum VehicleType {
  @JsonValue('MOTORCYCLE')
  motorcycle,
  @JsonValue('TRICYCLE')
  tricycle,
}

extension VehicleTypeX on VehicleType {
  String get apiValue => this == VehicleType.tricycle ? 'TRICYCLE' : 'MOTORCYCLE';
  String get label => this == VehicleType.tricycle ? 'Tricycle' : 'Motorcycle';
}

@JsonSerializable()
class LiveBikerLocation {
  const LiveBikerLocation({
    required this.lat,
    required this.lng,
    required this.headingDeg,
    required this.speedMps,
    required this.motionState,
    this.etaMinutes,
    this.lastSeenAt,
  });

  final double lat;
  final double lng;
  final double headingDeg;
  final double speedMps;
  final String motionState;
  final int? etaMinutes;
  final DateTime? lastSeenAt;

  factory LiveBikerLocation.fromJson(Map<String, dynamic> json) =>
      _$LiveBikerLocationFromJson(json);
  Map<String, dynamic> toJson() => _$LiveBikerLocationToJson(this);
}

@JsonSerializable()
class TripParticipantStudent {
  const TripParticipantStudent({
    required this.id,
    this.fullName,
    this.phone,
    this.faculty,
    this.verified = false,
  });

  final String id;
  final String? fullName;
  final String? phone;
  final String? faculty;
  final bool verified;

  factory TripParticipantStudent.fromJson(Map<String, dynamic> json) =>
      _$TripParticipantStudentFromJson(json);
  Map<String, dynamic> toJson() => _$TripParticipantStudentToJson(this);
}

@JsonSerializable()
class TripParticipantBiker {
  const TripParticipantBiker({
    required this.id,
    this.fullName,
    this.phone,
    this.plateNumber,
    this.securityBadgeNo,
    this.ratingAvg = 5.0,
    this.completedTripsCount = 0,
    this.verified = false,
    this.liveLocation,
  });

  final String id;
  final String? fullName;
  final String? phone;
  final String? plateNumber;
  final String? securityBadgeNo;
  final double ratingAvg;
  final int completedTripsCount;
  final bool verified;
  final LiveBikerLocation? liveLocation;

  factory TripParticipantBiker.fromJson(Map<String, dynamic> json) =>
      _$TripParticipantBikerFromJson(json);
  Map<String, dynamic> toJson() => _$TripParticipantBikerToJson(this);
}

@JsonSerializable()
class MotionTrailPoint {
  const MotionTrailPoint({
    required this.lat,
    required this.lng,
    required this.headingDeg,
    required this.speedMps,
    required this.motionState,
    required this.recordedAt,
  });

  final double lat;
  final double lng;
  final double headingDeg;
  final double speedMps;
  final String motionState;
  final DateTime recordedAt;

  factory MotionTrailPoint.fromJson(Map<String, dynamic> json) =>
      _$MotionTrailPointFromJson(json);
  Map<String, dynamic> toJson() => _$MotionTrailPointToJson(this);
}

@JsonSerializable()
class TripModel {
  const TripModel({
    required this.id,
    required this.status,
    required this.pickupLabel,
    required this.pickupLat,
    required this.pickupLng,
    required this.dropoffLabel,
    required this.dropoffLat,
    required this.dropoffLng,
    required this.originZoneId,
    required this.destinationZoneId,
    required this.fareKobo,
    required this.appFeeKobo,
    required this.bikerNetWalletKobo,
    required this.estMinutes,
    required this.paymentMethod,
    this.vehicleType = VehicleType.motorcycle,
    required this.createdAt,
    this.pinCode,
    this.shareToken,
    this.student,
    this.studentName,
    this.biker,
    this.bikerName,
    this.bikerPlate,
    this.motionTrail = const [],
    this.matchedAt,
    this.arrivedAt,
    this.pinVerifiedAt,
    this.startedAt,
    this.completedAt,
    this.cancelledAt,
    this.cancelReason,
    this.studentRating,
    this.bikerRating,
  });

  final String id;
  final TripStatus status;
  final String pickupLabel;
  final double pickupLat;
  final double pickupLng;
  final String dropoffLabel;
  final double dropoffLat;
  final double dropoffLng;
  final String originZoneId;
  final String destinationZoneId;
  final int fareKobo;
  final int appFeeKobo;
  final int bikerNetWalletKobo;
  final int estMinutes;
  final PaymentMethod paymentMethod;
  final VehicleType vehicleType;
  final String? pinCode;
  final String? shareToken;
  final TripParticipantStudent? student;
  final String? studentName;
  final TripParticipantBiker? biker;
  final String? bikerName;
  final String? bikerPlate;
  final List<MotionTrailPoint> motionTrail;
  final DateTime? matchedAt;
  final DateTime? arrivedAt;
  final DateTime? pinVerifiedAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? cancelledAt;
  final String? cancelReason;
  final int? studentRating;
  final int? bikerRating;
  final DateTime createdAt;

  bool get isActive =>
      status == TripStatus.requested ||
      status == TripStatus.matching ||
      status == TripStatus.assigned ||
      status == TripStatus.arrived ||
      status == TripStatus.inProgress;

  factory TripModel.fromJson(Map<String, dynamic> json) => _$TripModelFromJson(json);
  Map<String, dynamic> toJson() => _$TripModelToJson(this);
}

@JsonSerializable()
class IncomingTripOffer {
  const IncomingTripOffer({
    required this.tripId,
    required this.pickupLabel,
    required this.dropoffLabel,
    required this.pickupLat,
    required this.pickupLng,
    required this.pickupDistanceMeters,
    required this.fareKobo,
    required this.appFeeKobo,
    required this.bikerNetWalletKobo,
    required this.paymentMethod,
    this.vehicleType = VehicleType.motorcycle,
    required this.offerExpiresInSeconds,
  });

  final String tripId;
  final String pickupLabel;
  final String dropoffLabel;
  final double pickupLat;
  final double pickupLng;
  final int pickupDistanceMeters;
  final int fareKobo;
  final int appFeeKobo;
  final int bikerNetWalletKobo;
  final PaymentMethod paymentMethod;
  final VehicleType vehicleType;
  final int offerExpiresInSeconds;

  factory IncomingTripOffer.fromJson(Map<String, dynamic> json) =>
      _$IncomingTripOfferFromJson(json);
  Map<String, dynamic> toJson() => _$IncomingTripOfferToJson(this);
}
