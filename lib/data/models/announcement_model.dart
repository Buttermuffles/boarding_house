import 'package:equatable/equatable.dart';

class AnnouncementModel extends Equatable {
  final String id;
  final String landlordId;
  final String title;
  final String body;
  final String priority; // 'Normal' | 'Urgent' | 'Emergency'
  final bool isActive;
  final DateTime? expiryDate;
  final DateTime createdAt;
  final bool isRead;

  const AnnouncementModel({
    required this.id,
    required this.landlordId,
    required this.title,
    required this.body,
    required this.priority,
    required this.isActive,
    this.expiryDate,
    required this.createdAt,
    this.isRead = false,
  });

  bool get isUrgent => priority == 'Urgent' || priority == 'Emergency';
  bool get isExpired =>
      expiryDate != null && expiryDate!.isBefore(DateTime.now());

  factory AnnouncementModel.fromJson(Map<String, dynamic> json) =>
      AnnouncementModel(
        id: json['id'] as String,
        landlordId: json['landlord_id'] as String,
        title: json['title'] as String,
        body: json['body'] as String,
        priority: json['priority'] as String,
        isActive: json['is_active'] as bool? ?? true,
        expiryDate: json['expiry_date'] != null
            ? DateTime.parse(json['expiry_date'] as String)
            : null,
        createdAt: _parseDate(json['created_at']),
      );

  AnnouncementModel copyWith({
    String? id,
    String? landlordId,
    String? title,
    String? body,
    String? priority,
    bool? isActive,
    DateTime? expiryDate,
    DateTime? createdAt,
    bool? isRead,
  }) {
    return AnnouncementModel(
      id: id ?? this.id,
      landlordId: landlordId ?? this.landlordId,
      title: title ?? this.title,
      body: body ?? this.body,
      priority: priority ?? this.priority,
      isActive: isActive ?? this.isActive,
      expiryDate: expiryDate ?? this.expiryDate,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
    );
  }

  Map<String, dynamic> toJson() => {
        'landlord_id': landlordId,
        'title': title,
        'body': body,
        'priority': priority,
        'is_active': isActive,
        'expiry_date': expiryDate?.toIso8601String().split('T').first,
      };

  @override
  List<Object?> get props => [id, title, priority, isActive, createdAt];

  static DateTime _parseDate(dynamic v) {
    if (v is DateTime) return v;
    if (v is String && v.isNotEmpty) return DateTime.tryParse(v) ?? DateTime.now();
    return DateTime.now();
  }
}
