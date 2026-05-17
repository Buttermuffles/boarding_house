import 'package:equatable/equatable.dart';

class ProfileModel extends Equatable {
  final String id;
  final String role; // 'superadmin' | 'landlord' | 'tenant'
  final bool isActive;
  final String fullName;
  final String? email;
  final String? phone;
  final String? avatarUrl;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ProfileModel({
    required this.id,
    required this.role,
    required this.isActive,
    required this.fullName,
    this.email,
    this.phone,
    this.avatarUrl,
    this.emergencyContactName,
    this.emergencyContactPhone,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isLandlord => role == 'landlord';
  bool get isTenant => role == 'tenant';
  bool get isSuperadmin => role == 'superadmin';

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    final createdAt = _parseDateTime(json['created_at']);
    final updatedAt = _parseDateTime(json['updated_at'] ?? json['created_at']);

    return ProfileModel(
      id: json['id'] as String,
      role: (json['role'] as String?) ?? 'tenant',
      isActive: json['is_active'] as bool? ?? true,
      fullName: (json['full_name'] as String?) ?? '',
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      emergencyContactName: json['emergency_contact_name'] as String?,
      emergencyContactPhone: json['emergency_contact_phone'] as String?,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  static DateTime _parseDateTime(dynamic value) {
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role,
      'is_active': isActive,
        'full_name': fullName,
        'email': email,
        'phone': phone,
        'avatar_url': avatarUrl,
        'emergency_contact_name': emergencyContactName,
        'emergency_contact_phone': emergencyContactPhone,
      };

  ProfileModel copyWith({
    String? fullName,
    String? email,
    String? phone,
    String? avatarUrl,
    String? emergencyContactName,
    String? emergencyContactPhone,
  }) =>
      ProfileModel(
        id: id,
        role: role,
        isActive: isActive,
        fullName: fullName ?? this.fullName,
        email: email ?? this.email,
        phone: phone ?? this.phone,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        emergencyContactName:
            emergencyContactName ?? this.emergencyContactName,
        emergencyContactPhone:
            emergencyContactPhone ?? this.emergencyContactPhone,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      );

  @override
  List<Object?> get props => [id, role, isActive, fullName, email, phone, avatarUrl];
}
