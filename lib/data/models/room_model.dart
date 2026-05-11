import 'package:equatable/equatable.dart';

class RoomModel extends Equatable {
  final String id;
  final String landlordId;
  final String roomNumber;
  final String roomType; // 'Single' | 'Double' | 'Suite' | 'Studio'
  final int floor;
  final String status; // 'Available' | 'Occupied' | 'Maintenance' | 'Reserved'
  final double monthlyRate;
  final int? capacity;
  final String? description;
  final List<String> amenities;
  final List<String> photoUrls;
  final double electricMeterInitial;
  final double waterMeterInitial;
  final DateTime createdAt;
  final DateTime updatedAt;

  const RoomModel({
    required this.id,
    required this.landlordId,
    required this.roomNumber,
    required this.roomType,
    required this.floor,
    required this.status,
    required this.monthlyRate,
    this.capacity,
    this.description,
    required this.amenities,
    required this.photoUrls,
    required this.electricMeterInitial,
    required this.waterMeterInitial,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isAvailable => status == 'Available';
  bool get isOccupied => status == 'Occupied';

  factory RoomModel.fromJson(Map<String, dynamic> json) => RoomModel(
        id: json['id'] as String,
        landlordId: json['landlord_id'] as String,
        roomNumber: json['room_number'] as String,
        roomType: json['room_type'] as String,
        floor: (json['floor'] as num).toInt(),
        status: json['status'] as String,
        monthlyRate: (json['monthly_rate'] as num).toDouble(),
        capacity: (json['capacity'] as int?) ?? (json['capacity'] as num?)?.toInt(),
        description: json['description'] as String?,
        amenities: (json['amenities'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
        photoUrls: (json['photo_urls'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
        electricMeterInitial:
            (json['electric_meter_initial'] as num?)?.toDouble() ?? 0,
        waterMeterInitial:
            (json['water_meter_initial'] as num?)?.toDouble() ?? 0,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse(json['updated_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'landlord_id': landlordId,
        'room_number': roomNumber,
        'room_type': roomType,
        'floor': floor,
        'status': status,
        'monthly_rate': monthlyRate,
        'capacity': capacity,
        'description': description,
        'amenities': amenities,
        'photo_urls': photoUrls,
        'electric_meter_initial': electricMeterInitial,
        'water_meter_initial': waterMeterInitial,
      };

  RoomModel copyWith({
    String? roomNumber,
    String? roomType,
    int? floor,
    String? status,
    double? monthlyRate,
    int? capacity,
    String? description,
    List<String>? amenities,
    List<String>? photoUrls,
    double? electricMeterInitial,
    double? waterMeterInitial,
  }) =>
      RoomModel(
        id: id,
        landlordId: landlordId,
        roomNumber: roomNumber ?? this.roomNumber,
        roomType: roomType ?? this.roomType,
        floor: floor ?? this.floor,
        status: status ?? this.status,
        monthlyRate: monthlyRate ?? this.monthlyRate,
        capacity: capacity ?? this.capacity,
        description: description ?? this.description,
        amenities: amenities ?? this.amenities,
        photoUrls: photoUrls ?? this.photoUrls,
        electricMeterInitial: electricMeterInitial ?? this.electricMeterInitial,
        waterMeterInitial: waterMeterInitial ?? this.waterMeterInitial,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      );

  @override
  List<Object?> get props =>
      [id, roomNumber, status, monthlyRate, floor, roomType, capacity];
}
