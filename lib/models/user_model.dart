import 'package:json_annotation/json_annotation.dart';

part 'user_model.g.dart';

enum UserRole {
  @JsonValue('STUDENT')
  student,
  @JsonValue('BIKER')
  biker,
  @JsonValue('SECURITY')
  security,
  @JsonValue('SUPER_ADMIN')
  superAdmin,
}

enum UserStatus {
  @JsonValue('PENDING')
  pending,
  @JsonValue('ACTIVE')
  active,
  @JsonValue('SUSPENDED')
  suspended,
  @JsonValue('REJECTED')
  rejected,
}

enum VerificationStatus {
  @JsonValue('UNSUBMITTED')
  unsubmitted,
  @JsonValue('PENDING')
  pending,
  @JsonValue('VERIFIED')
  verified,
  @JsonValue('REJECTED')
  rejected,
}

@JsonSerializable()
class FudUser {
  const FudUser({
    required this.id,
    required this.email,
    required this.role,
    required this.status,
    this.fullName,
    this.phone,
    this.bikerVerificationStatus,
    this.studentVerificationStatus,
  });

  final String id;
  final String email;
  final String? fullName;
  final String? phone;
  final UserRole role;
  final UserStatus status;
  final VerificationStatus? bikerVerificationStatus;
  final VerificationStatus? studentVerificationStatus;

  factory FudUser.fromJson(Map<String, dynamic> json) => _$FudUserFromJson(json);
  Map<String, dynamic> toJson() => _$FudUserToJson(this);
}

@JsonSerializable()
class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresInSeconds,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;
  final int expiresInSeconds;
  final FudUser user;

  factory AuthSession.fromJson(Map<String, dynamic> json) => _$AuthSessionFromJson(json);
  Map<String, dynamic> toJson() => _$AuthSessionToJson(this);
}

@JsonSerializable()
class TrustedContact {
  const TrustedContact({
    required this.id,
    required this.name,
    required this.relationship,
    required this.phone,
  });

  final String id;
  final String name;
  final String relationship;
  final String phone;

  factory TrustedContact.fromJson(Map<String, dynamic> json) =>
      _$TrustedContactFromJson(json);
  Map<String, dynamic> toJson() => _$TrustedContactToJson(this);
}
