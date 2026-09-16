import 'dart:io';
import 'package:dio/dio.dart';
import 'package:latlong2/latlong.dart';
import '../../orders/data/models/order_model.dart';

/// Model hasil kalkulasi optimasi rute dari ORS
class RouteOptimizationResult {
  final List<String> orderedOrderIds;
  final String? polylineGeometry;
  final double totalDistanceMeters;
  final double totalDurationSeconds;

  const RouteOptimizationResult({
    required this.orderedOrderIds,
    this.polylineGeometry,
    required this.totalDistanceMeters,
    required this.totalDurationSeconds,
  });
}

/// Custom exception untuk penanganan error di lapangan
class RouteOptimizationException implements Exception {
  final String message;
  final bool isOfflineError;

  const RouteOptimizationException(
    this.message, {
    this.isOfflineError = false,
  });

  @override
  String toString() => message;
}

class ORSRepository {
  final Dio _dio;
  final String _defaultApiKey;

  // Endpoint resmi ORS Optimization API (VROOM solver)
  static const String _optimizationEndpoint =
      'https://api.openrouteservice.org/optimization';

  ORSRepository({
    Dio? dio,
    String defaultApiKey = '',
  })  : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 25),
                headers: {
                  'Content-Type': 'application/json; charset=utf-8',
                  'Accept': 'application/json, application/geo+json',
                },
              ),
            ),
        _defaultApiKey = defaultApiKey;

  /// Mengkalkulasi urutan rute terdekat (Traveling Salesperson Problem / VRP)
  /// [startLocation] : Lokasi bengkel / posisi awal teknisi (LatLng)
  /// [orders]        : Daftar order aktif yang akan dikunjungi hari ini
  /// [apiKey]        : Token API OpenRouteService (opsional jika sudah diset di constructor)
  Future<RouteOptimizationResult> optimizeRoute({
    required LatLng startLocation,
    required List<OrderModel> orders,
    String? apiKey,
  }) async {
    final activeApiKey = apiKey ?? _defaultApiKey;
    if (activeApiKey.isEmpty) {
      throw const RouteOptimizationException(
        'API Key OpenRouteService belum diatur. Silakan masukkan API Key di pengaturan aplikasi.',
      );
    }

    if (orders.isEmpty) {
      return const RouteOptimizationResult(
        orderedOrderIds: [],
        totalDistanceMeters: 0,
        totalDurationSeconds: 0,
      );
    }

    // CATATAN ARSITEKTUR KRUSIAL:
    // API VROOM/ORS mewajibkan 'id' bernilai integer positif.
    // Karena ID Firestore berbentuk String (UUID / random hash), kita buat tabel pemetaan lokal (Int <-> String OrderId).
    final Map<int, String> intToOrderIdMap = {};
    final List<Map<String, dynamic>> jobsPayload = [];

    for (int i = 0; i < orders.length; i++) {
      final order = orders[i];
      final numericId = i + 1;
      intToOrderIdMap[numericId] = order.id ?? 'order_$numericId';

      jobsPayload.add({
        'id': numericId,
        // PENTING: ORS menggunakan format koordinat [Longitude, Latitude]
        'location': [order.location.longitude, order.location.latitude],
        // Estimasi durasi pengerjaan di tempat per pelanggan (misal: 1800 detik / 30 menit)
        'service': 1800,
      });
    }

    // Konfigurasi kendaraan teknisi (Vehicle)
    final vehiclePayload = {
      'id': 1,
      'profile': 'driving-car',
      // Titik keberangkatan teknisi (bengkel / lokasi sekarang)
      'start': [startLocation.longitude, startLocation.latitude],
    };

    final requestBody = {
      'jobs': jobsPayload,
      'vehicles': [vehiclePayload],
      'options': {
        'g': true, // Meminta ORS mengembalikan string encoded polyline (geometri rute)
      },
    };

    try {
      final response = await _dio.post(
        _optimizationEndpoint,
        data: requestBody,
        options: Options(
          headers: {
            'Authorization': activeApiKey,
          },
        ),
      );

      final data = response.data as Map<String, dynamic>;
      final routes = data['routes'] as List<dynamic>?;

      if (routes == null || routes.isEmpty) {
        throw const RouteOptimizationException(
          'Tidak ada rute yang dapat dihitung dari koordinat yang diberikan.',
        );
      }

      final firstRoute = routes[0] as Map<String, dynamic>;
      final steps = firstRoute['steps'] as List<dynamic>? ?? [];

      // Ekstraksi urutan pekerjaan (jobs) dari respons langkah rute
      final List<String> orderedOrderIds = [];
      for (final step in steps) {
        if (step['type'] == 'job') {
          final jobId = step['job'] ?? step['id'];
          if (jobId != null && intToOrderIdMap.containsKey(jobId)) {
            orderedOrderIds.add(intToOrderIdMap[jobId]!);
          }
        }
      }

      final totalDistance = (firstRoute['distance'] as num?)?.toDouble() ?? 0.0;
      final totalDuration = (firstRoute['duration'] as num?)?.toDouble() ?? 0.0;
      final polylineGeometry = firstRoute['geometry'] as String?;

      return RouteOptimizationResult(
        orderedOrderIds: orderedOrderIds,
        polylineGeometry: polylineGeometry,
        totalDistanceMeters: totalDistance,
        totalDurationSeconds: totalDuration,
      );
    } on DioException catch (e) {
      // Penanganan khusus error jaringan (Sinyal Pegunungan Hilang)
      if (e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.connectionTimeout ||
          e.error is SocketException) {
        throw const RouteOptimizationException(
          'Gagal terhubung ke server OpenRouteService. Sinyal internet tidak tersedia di lokasi ini. '
          'Lakukan optimasi rute saat masih berada di bengkel / area dengan koneksi internet.',
          isOfflineError: true,
        );
      }

      if (e.response?.statusCode == 401 || e.response?.statusCode == 403) {
        throw const RouteOptimizationException(
          'Otentikasi ORS gagal. Periksa kembali ORS API Key Anda.',
        );
      }

      if (e.response?.statusCode == 400) {
        final errorDetail = e.response?.data?['error'] ?? 'Bad Request';
        throw RouteOptimizationException(
          'Format koordinat atau data rute ditolak oleh server ORS: $errorDetail',
        );
      }

      throw RouteOptimizationException(
        'Terjadi kesalahan saat mengkalkulasi rute (${e.response?.statusCode}): ${e.message}',
      );
    } catch (e) {
      if (e is RouteOptimizationException) rethrow;
      throw RouteOptimizationException('Kesalahan tak terduga: $e');
    }
  }
}
