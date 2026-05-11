import 'package:equatable/equatable.dart';
import 'profile_model.dart';
import 'room_model.dart';

class TenantModel extends Equatable {
  final String id;
  final String? userId;
  final String landlordId;
  final String? roomId;
  final DateTime moveInDate;
  final DateTime? moveOutDate;
  final double depositPaid;
  final double depositReturned;
  final double? monthlyRent;
  final double? depositAmount;
  final bool isActive;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Joined fields
  final ProfileModel? profile;
  final RoomModel? room;

  const TenantModel({
    required this.id,
    this.userId,
    required this.landlordId,
    this.roomId,
    required this.moveInDate,
    this.moveOutDate,
    required this.depositPaid,
    required this.depositReturned,
    this.monthlyRent,
    this.depositAmount,
    required this.isActive,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.profile,
    this.room,
  });

  String get displayName => profile?.fullName ?? 'Unknown Tenant';
  String get roomDisplay => room?.roomNumber ?? roomId ?? '—';

  factory TenantModel.fromJson(Map<String, dynamic> json) => TenantModel(
        id: json['id'] as String,
        userId: json['user_id'] as String?,
        landlordId: json['landlord_id'] as String,
        roomId: json['room_id'] as String?,
        moveInDate: _parseDate(json['move_in_date']),
        moveOutDate: json['move_out_date'] != null
            ? _parseDate(json['move_out_date'])
            : null,
        depositPaid: (json['deposit_paid'] as num?)?.toDouble() ?? 0,
        depositReturned: (json['deposit_returned'] as num?)?.toDouble() ?? 0,
        monthlyRent: (json['monthly_rent'] as num?)?.toDouble(),
        depositAmount: (json['deposit_amount'] as num?)?.toDouble(),
        isActive: json['is_active'] as bool? ?? true,
        notes: json['notes'] as String?,
        createdAt: _parseDate(json['created_at']),
        updatedAt: _parseDate(json['updated_at']),
        profile: json['profiles'] != null
            ? ProfileModel.fromJson(
                json['profiles'] as Map<String, dynamic>)
            : null,
        room: json['rooms'] != null
            ? RoomModel.fromJson(json['rooms'] as Map<String, dynamic>)
            : null,
      );

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'landlord_id': landlordId,
        'room_id': roomId,
        'move_in_date': moveInDate.toIso8601String().split('T').first,
        'move_out_date': moveOutDate?.toIso8601String().split('T').first,
        'deposit_paid': depositPaid,
        'deposit_returned': depositReturned,
        'monthly_rent': monthlyRent,
        'deposit_amount': depositAmount,
        'is_active': isActive,
        'notes': notes,
      };

  TenantModel copyWith({
    String? userId,
    String? roomId,
    DateTime? moveOutDate,
    double? depositPaid,
    double? depositReturned,
    double? monthlyRent,
    double? depositAmount,
    bool? isActive,
    String? notes,
  }) =>
      TenantModel(
        id: id,
        userId: userId ?? this.userId,
        landlordId: landlordId,
        roomId: roomId ?? this.roomId,
        moveInDate: moveInDate,
        moveOutDate: moveOutDate ?? this.moveOutDate,
        depositPaid: depositPaid ?? this.depositPaid,
        depositReturned: depositReturned ?? this.depositReturned,
        monthlyRent: monthlyRent ?? this.monthlyRent,
        depositAmount: depositAmount ?? this.depositAmount,
        isActive: isActive ?? this.isActive,
        notes: notes ?? this.notes,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
        profile: profile,
        room: room,
      );

  @override
  List<Object?> get props =>
      [id, userId, landlordId, roomId, isActive, moveInDate, monthlyRent, depositAmount];

  static DateTime _parseDate(dynamic v) {
    if (v is DateTime) return v;
    if (v is String && v.isNotEmpty) return DateTime.tryParse(v) ?? DateTime.now();
    return DateTime.now();
  }
}
