import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'order_model.freezed.dart';
part 'order_model.g.dart';

/// Jenis layanan yang ditangani teknisi
enum ServiceType {
  @JsonValue('TV_CRT')
  tvCrt,
  @JsonValue('WASHING_MACHINE')
  washingMachine,
  @JsonValue('AUDIO')
  audio,
  @JsonValue('PCB_REPAIR')
  pcbRepair,
  @JsonValue('OTHER')
  other;

  String get displayName {
    switch (this) {
      case ServiceType.tvCrt:
        return 'TV Tabung (CRT)';
      case ServiceType.washingMachine:
        return 'Mesin Cuci';
      case ServiceType.audio:
        return 'Audio System';
      case ServiceType.pcbRepair:
        return 'Perbaikan Modul PCB';
      case ServiceType.other:
        return 'Lainnya / Umum';
    }
  }
}

/// Status alur pengerjaan order
enum OrderStatus {
  @JsonValue('QUEUED')
  queued,
  @JsonValue('SCHEDULED')
  scheduled,
  @JsonValue('IN_PROGRESS')
  inProgress,
  @JsonValue('COMPLETED')
  completed,
  @JsonValue('CANCELLED')
  cancelled;

  String get displayName {
    switch (this) {
      case OrderStatus.queued:
        return 'Dalam Antrean';
      case OrderStatus.scheduled:
        return 'Terjadwal Rute';
      case OrderStatus.inProgress:
        return 'Sedang Dikerjakan';
      case OrderStatus.completed:
        return 'Selesai';
      case OrderStatus.cancelled:
        return 'Dibatalkan';
    }
  }
}

/// Koordinat & detail lokasi rumah pelanggan
@freezed
class OrderLocation with _$OrderLocation {
  const factory OrderLocation({
    required double latitude,
    required double longitude,
    String? addressDetail,
    String? landmark,
  }) = _OrderLocation;

  factory OrderLocation.fromJson(Map<String, dynamic> json) =>
      _$OrderLocationFromJson(json);
}

/// Item checklist peralatan bawaan per order
@freezed
class EquipmentItem with _$EquipmentItem {
  const factory EquipmentItem({
    required String itemId,
    required String name,
    @Default(false) bool isChecked,
  }) = _EquipmentItem;

  factory EquipmentItem.fromJson(Map<String, dynamic> json) =>
      _$EquipmentItemFromJson(json);
}

/// Converter kustom untuk menjembatani Timestamp Firestore dengan DateTime Dart
class TimestampNullableConverter implements JsonConverter<DateTime?, dynamic> {
  const TimestampNullableConverter();

  @override
  DateTime? fromJson(dynamic json) {
    if (json == null) return null;
    if (json is Timestamp) return json.toDate();
    if (json is String) return DateTime.tryParse(json);
    if (json is int) return DateTime.fromMillisecondsSinceEpoch(json);
    return null;
  }

  @override
  dynamic toJson(DateTime? date) {
    if (date == null) return null;
    return Timestamp.fromDate(date);
  }
}

/// Model data utama untuk antrean dan rute servis lapangan
@freezed
class OrderModel with _$OrderModel {
  const OrderModel._();

  const factory OrderModel({
    String? id,
    required String customerName,
    required String phoneNumber,
    required ServiceType serviceType,
    required OrderLocation location,
    @Default([]) List<EquipmentItem> equipmentChecklist,
    @Default(OrderStatus.queued) OrderStatus status,
    int? routeOrderIndex,
    String? notes,
    required String scheduledDate, // Format YYYY-MM-DD
    @TimestampNullableConverter() DateTime? createdAt,
    @TimestampNullableConverter() DateTime? updatedAt,
  }) = _OrderModel;

  factory OrderModel.fromJson(Map<String, dynamic> json) =>
      _$OrderModelFromJson(json);

  /// Factory untuk memetakan DocumentSnapshot Firestore langsung ke model
  factory OrderModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    if (data == null) {
      throw Exception('Data dokumen tidak ditemukan untuk ID: ${doc.id}');
    }
    return OrderModel.fromJson({
      ...data,
      'id': doc.id,
    });
  }

  /// Konversi data ke format Map yang siap disimpan di Firestore (tanpa ID)
  Map<String, dynamic> toFirestore() {
    final map = toJson();
    map.remove('id');
    return map;
  }
}
