import 'package:equatable/equatable.dart';

class MaintenanceRequestModel extends Equatable {
  final String id;
  final String tenantId;
  final String landlordId;
  final String? roomId;
  final String category;
  final String title;
  final String description;
  final String urgency; // 'Low' | 'Normal' | 'High' | 'Emergency'
  final String status; // 'Pending' | 'In Progress' | 'Resolved' | 'Cancelled'
  final String? remarks;
  final List<String> photoUrls;
  final DateTime? resolvedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Joined
  final String? tenantName;
  final String? roomNumber;

  const MaintenanceRequestModel({
    required this.id,
    required this.tenantId,
    required this.landlordId,
    this.roomId,
    required this.category,
    required this.title,
    required this.description,
    required this.urgency,
    required this.status,
    this.remarks,
    required this.photoUrls,
    this.resolvedAt,
    required this.createdAt,
    required this.updatedAt,
    this.tenantName,
    this.roomNumber,
  });

  bool get isPending => status == 'Pending';
  bool get isResolved => status == 'Resolved';
  bool get isEmergency => urgency == 'Emergency';

  factory MaintenanceRequestModel.fromJson(Map<String, dynamic> json) =>
      MaintenanceRequestModel(
        id: json['id'] as String,
        tenantId: json['tenant_id'] as String,
        landlordId: json['landlord_id'] as String,
        roomId: json['room_id'] as String?,
        category: json['category'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        urgency: json['urgency'] as String,
        status: json['status'] as String,
        remarks: json['remarks'] as String?,
        photoUrls: (json['photo_urls'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
        resolvedAt: json['resolved_at'] != null
            ? _parseDate(json['resolved_at'])
            : null,
        createdAt: _parseDate(json['created_at']),
        updatedAt: _parseDate(json['updated_at']),
        tenantName: json['tenant_name'] as String?,
        roomNumber: json['room_number'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'tenant_id': tenantId,
        'landlord_id': landlordId,
        'room_id': roomId,
        'category': category,
        'title': title,
        'description': description,
        'urgency': urgency,
        'status': status,
        'remarks': remarks,
        'photo_urls': photoUrls,
      };

  MaintenanceRequestModel copyWith({
    String? status,
    String? remarks,
    DateTime? resolvedAt,
  }) =>
      MaintenanceRequestModel(
        id: id,
        tenantId: tenantId,
        landlordId: landlordId,
        roomId: roomId,
        category: category,
        title: title,
        description: description,
        urgency: urgency,
        status: status ?? this.status,
        remarks: remarks ?? this.remarks,
        photoUrls: photoUrls,
        resolvedAt: resolvedAt ?? this.resolvedAt,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
        tenantName: tenantName,
        roomNumber: roomNumber,
      );

  @override
  List<Object?> get props =>
      [id, tenantId, status, urgency, category, createdAt];

  static DateTime _parseDate(dynamic v) {
    if (v is DateTime) return v;
    if (v is String && v.isNotEmpty) return DateTime.tryParse(v) ?? DateTime.now();
    return DateTime.now();
  }
}
