// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FudUser _$FudUserFromJson(Map<String, dynamic> json) => FudUser(
  id: json['id'] as String,
  email: json['email'] as String,
  role: $enumDecode(_$UserRoleEnumMap, json['role']),
  status: $enumDecode(_$UserStatusEnumMap, json['status']),
  fullName: json['fullName'] as String?,
  phone: json['phone'] as String?,
  hasPin: json['hasPin'] as bool? ?? false,
  bikerVerificationStatus: $enumDecodeNullable(
    _$VerificationStatusEnumMap,
    json['bikerVerificationStatus'],
  ),
  studentVerificationStatus: $enumDecodeNullable(
    _$VerificationStatusEnumMap,
    json['studentVerificationStatus'],
  ),
);

Map<String, dynamic> _$FudUserToJson(FudUser instance) => <String, dynamic>{
  'id': instance.id,
  'email': instance.email,
  'fullName': instance.fullName,
  'phone': instance.phone,
  'role': _$UserRoleEnumMap[instance.role]!,
  'status': _$UserStatusEnumMap[instance.status]!,
  'hasPin': instance.hasPin,
  'bikerVerificationStatus':
      _$VerificationStatusEnumMap[instance.bikerVerificationStatus],
  'studentVerificationStatus':
      _$VerificationStatusEnumMap[instance.studentVerificationStatus],
};

const _$UserRoleEnumMap = {
  UserRole.student: 'STUDENT',
  UserRole.biker: 'BIKER',
  UserRole.gateSecurity: 'GATE_SECURITY',
  UserRole.security: 'SECURITY',
  UserRole.superAdmin: 'SUPER_ADMIN',
};

const _$UserStatusEnumMap = {
  UserStatus.pending: 'PENDING',
  UserStatus.active: 'ACTIVE',
  UserStatus.suspended: 'SUSPENDED',
  UserStatus.rejected: 'REJECTED',
};

const _$VerificationStatusEnumMap = {
  VerificationStatus.unsubmitted: 'UNSUBMITTED',
  VerificationStatus.pending: 'PENDING',
  VerificationStatus.verified: 'VERIFIED',
  VerificationStatus.rejected: 'REJECTED',
};

AuthSession _$AuthSessionFromJson(Map<String, dynamic> json) => AuthSession(
  accessToken: json['accessToken'] as String,
  refreshToken: json['refreshToken'] as String,
  expiresInSeconds: (json['expiresInSeconds'] as num).toInt(),
  user: FudUser.fromJson(json['user'] as Map<String, dynamic>),
);

Map<String, dynamic> _$AuthSessionToJson(AuthSession instance) =>
    <String, dynamic>{
      'accessToken': instance.accessToken,
      'refreshToken': instance.refreshToken,
      'expiresInSeconds': instance.expiresInSeconds,
      'user': instance.user,
    };

TrustedContact _$TrustedContactFromJson(Map<String, dynamic> json) =>
    TrustedContact(
      id: json['id'] as String,
      name: json['name'] as String,
      relationship: json['relationship'] as String,
      phone: json['phone'] as String,
    );

Map<String, dynamic> _$TrustedContactToJson(TrustedContact instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'relationship': instance.relationship,
      'phone': instance.phone,
    };
