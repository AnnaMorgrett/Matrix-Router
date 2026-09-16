import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../features/orders/data/models/order_model.dart';
import '../features/route_optimization/data/repositories/ors_repository.dart';
import 'database/firestore_service.dart';
import 'services/app_intents_service.dart';

// Re-export providers dari FirestoreService & AppIntentsService agar mudah diakses 1 pintu
export 'database/firestore_service.dart'
    show firestoreServiceProvider, dailyOrdersStreamProvider;
export 'services/app_intents_service.dart' show appIntentsServiceProvider;
export '../features/route_optimization/data/repositories/ors_repository.dart'
    show orsRepositoryProvider, RouteOptimizationResult, RouteOptimizationException;

/// Provider untuk instance Dio dengan timeout yang dioptimalkan untuk sinyal pegunungan
final dioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 25),
      sendTimeout: const Duration(seconds: 15),
      headers: {
        'Content-Type': 'application/json; charset=utf-8',
        'Accept': 'application/json, application/geo+json',
      },
    ),
  );
});

/// Provider API Key OpenRouteService (dapat diubah dinamis via UI Pengaturan)
final orsApiKeyProvider = StateProvider<String>((ref) {
  // API Key riil OpenRouteService
  return 'eyJvcmciOiI1YjNjZTM1OTc4NTExMTAwMDFjZjYyNDgiLCJpZCI6IjFkNGJmZmUwNzc3ZTQ5Mzk5NTE1ZjcxOTExZTI3ZDUyIiwiaCI6Im11cm11cjY0In0=';
});

/// Provider koordinat awal / Basecamp teknisi (Bengkel / Titik Keberangkatan)
/// Default: Area Karanganyar / Lereng Barat Gunung Lawu (-7.6298, 111.1754)
final technicianStartLocationProvider = StateProvider<LatLng>((ref) {
  return const LatLng(-7.6298, 111.1754);
});

/// Provider tanggal kerja yang sedang aktif dilihat (Format YYYY-MM-DD)
final selectedDateProvider = StateProvider<String>((ref) {
  return DateFormat('yyyy-MM-dd').format(DateTime.now());
});

/// Provider untuk ORSRepository
final orsRepositoryProvider = Provider<ORSRepository>((ref) {
  final dio = ref.watch(dioProvider);
  final apiKey = ref.watch(orsApiKeyProvider);
  return ORSRepository(dio: dio, defaultApiKey: apiKey);
});

/// Provider untuk controller optimasi rute
/// Menghubungkan Firestore dengan kalkulasi TSP ORS
final routeOptimizationControllerProvider =
    StateNotifierProvider<RouteOptimizationController, AsyncValue<RouteOptimizationResult?>>(
  (ref) {
    final orsRepository = ref.watch(orsRepositoryProvider);
    final firestoreService = ref.watch(firestoreServiceProvider);
    return RouteOptimizationController(
      orsRepository: orsRepository,
      firestoreService: firestoreService,
    );
  },
);

/// StateNotifier untuk mengelola proses optimasi rute dan penyimpanan hasil ke Firestore
class RouteOptimizationController
    extends StateNotifier<AsyncValue<RouteOptimizationResult?>> {
  final ORSRepository _orsRepository;
  final FirestoreService _firestoreService;

  RouteOptimizationController({
    required ORSRepository orsRepository,
    required FirestoreService firestoreService,
  })  : _orsRepository = orsRepository,
        _firestoreService = firestoreService,
        super(const AsyncValue.data(null));

  /// Menjalankan optimasi TSP dan otomatis meng-update urutan antrean ke Firestore
  Future<RouteOptimizationResult?> calculateAndApplyOptimalRoute({
    required LatLng startLocation,
    required List<OrderModel> orders,
    String? apiKey,
  }) async {
    state = const AsyncValue.loading();

    try {
      // 1. Hitung urutan terbaik via ORS API
      final result = await _orsRepository.optimizeRoute(
        startLocation: startLocation,
        orders: orders,
        apiKey: apiKey,
      );

      // 2. Jika sukses, buat mapping orderId -> routeIndex (1, 2, 3...)
      final Map<String, int> orderIdToIndexMap = {};
      for (int i = 0; i < result.orderedOrderIds.length; i++) {
        final orderId = result.orderedOrderIds[i];
        orderIdToIndexMap[orderId] = i + 1;
      }

      // 3. Simpan perubahan urutan ke Firestore (otomatis sync lokal & remote)
      if (orderIdToIndexMap.isNotEmpty) {
        await _firestoreService.updateRouteOrderIndexes(orderIdToIndexMap);
      }

      state = AsyncValue.data(result);
      return result;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }
}
