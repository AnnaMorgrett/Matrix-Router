import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/orders/data/models/order_model.dart';

/// Provider singleton untuk FirestoreService
final firestoreServiceProvider = Provider<FirestoreService>((ref) {
  return FirestoreService();
});

/// Stream provider untuk memantau antrean harian secara reaktif (bekerja mulus saat offline)
final dailyOrdersStreamProvider =
    StreamProvider.family<List<OrderModel>, String>((ref, scheduledDate) {
  final service = ref.watch(firestoreServiceProvider);
  return service.streamDailyOrders(scheduledDate);
});

class FirestoreService {
  final FirebaseFirestore _firestore;

  FirestoreService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance {
    _initializeOfflinePersistence();
  }

  /// Memastikan persistence offline aktif dengan kapasitas cache tak terbatas
  /// Sangat krusial saat bekerja di pegunungan tanpa sinyal seluler
  void _initializeOfflinePersistence() {
    _firestore.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  }

  CollectionReference<Map<String, dynamic>> get _ordersCollection =>
      _firestore.collection('service_orders');

  /// Menambahkan order baru ke Firestore
  /// Otomatis tersimpan di cache lokal jika tidak ada koneksi internet
  Future<String> addOrder(OrderModel order) async {
    try {
      final now = DateTime.now();
      final orderWithTimestamps = order.copyWith(
        createdAt: now,
        updatedAt: now,
      );

      final docRef = await _ordersCollection.add(orderWithTimestamps.toFirestore());
      return docRef.id;
    } catch (e) {
      rethrow;
    }
  }

  /// Memperbarui data order yang sudah ada
  Future<void> updateOrder(OrderModel order) async {
    if (order.id == null || order.id!.isEmpty) {
      throw ArgumentError('Order ID tidak boleh kosong saat melakukan pembaruan');
    }

    try {
      final updatedData = order.copyWith(updatedAt: DateTime.now()).toFirestore();
      await _ordersCollection.doc(order.id).update(updatedData);
    } catch (e) {
      rethrow;
    }
  }

  /// Mengambil daftar order berdasarkan tanggal servis (One-time fetch / Future)
  /// Prioritas mengambil dari cache lokal jika koneksi terputus
  Future<List<OrderModel>> getDailyOrders(String scheduledDate) async {
    try {
      final snapshot = await _ordersCollection
          .where('scheduledDate', isEqualTo: scheduledDate)
          .orderBy('routeOrderIndex', descending: false)
          .get(const GetOptions(source: Source.serverAndCache));

      return snapshot.docs.map((doc) => OrderModel.fromFirestore(doc)).toList();
    } catch (e) {
      // Fallback eksplisit ke cache lokal jika server tidak dapat dihubungi
      final localSnapshot = await _ordersCollection
          .where('scheduledDate', isEqualTo: scheduledDate)
          .get(const GetOptions(source: Source.cache));

      return localSnapshot.docs
          .map((doc) => OrderModel.fromFirestore(doc))
          .toList();
    }
  }

  /// Stream reaktif untuk antrean harian
  /// Memberikan data lokal seketika (instant load) dan menyinkronkan saat ada sinyal
  Stream<List<OrderModel>> streamDailyOrders(String scheduledDate) {
    return _ordersCollection
        .where('scheduledDate', isEqualTo: scheduledDate)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
      final orders =
          snapshot.docs.map((doc) => OrderModel.fromFirestore(doc)).toList();

      // Urutkan secara lokal berdasarkan routeOrderIndex (jika ada) lalu createdAt
      orders.sort((a, b) {
        if (a.routeOrderIndex != null && b.routeOrderIndex != null) {
          return a.routeOrderIndex!.compareTo(b.routeOrderIndex!);
        }
        if (a.routeOrderIndex != null) return -1;
        if (b.routeOrderIndex != null) return 1;
        return (a.createdAt ?? DateTime.now())
            .compareTo(b.createdAt ?? DateTime.now());
      });

      return orders;
    });
  }

  /// Memperbarui checklist peralatan bawaan langsung per order
  Future<void> updateEquipmentChecklist(
    String orderId,
    List<EquipmentItem> checklist,
  ) async {
    try {
      await _ordersCollection.doc(orderId).update({
        'equipmentChecklist': checklist.map((item) => item.toJson()).toList(),
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      rethrow;
    }
  }

  /// Batch update urutan rute (setelah kalkulasi TSP ORS selesai)
  Future<void> updateRouteOrderIndexes(Map<String, int> orderIdToIndexMap) async {
    final batch = _firestore.batch();

    for (final entry in orderIdToIndexMap.entries) {
      final docRef = _ordersCollection.doc(entry.key);
      batch.update(docRef, {
        'routeOrderIndex': entry.value,
        'status': OrderStatus.scheduled.name.toUpperCase(),
        'updatedAt': Timestamp.now(),
      });
    }

    await batch.commit();
  }

  /// Menghapus order
  Future<void> deleteOrder(String orderId) async {
    try {
      await _ordersCollection.doc(orderId).delete();
    } catch (e) {
      rethrow;
    }
  }
}
