import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/providers.dart';
import '../../route_optimization/presentation/widgets/route_map_preview.dart';
import '../widgets/order_card.dart';
import 'order_form_screen.dart';

/// Layar Utama (Main Dashboard) Matrix Router
/// Menampilkan antrean harian teknisi, indikator offline-cache,
/// dan tombol raksasa untuk kalkulasi optimasi rute terdekat.
class OrderQueueScreen extends ConsumerWidget {
  const OrderQueueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedDateProvider);
    final dailyOrdersAsync = ref.watch(dailyOrdersStreamProvider(selectedDate));
    final optimizationState = ref.watch(routeOptimizationControllerProvider);
    final startLocation = ref.watch(technicianStartLocationProvider);

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.blueGrey.shade900,
        foregroundColor: Colors.white,
        elevation: 2,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Matrix Router',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 20,
                letterSpacing: 0.5,
              ),
            ),
            Text(
              DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(DateTime.now()),
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade400,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          // Indikator Status Penyimpanan Lokal / Offline Persistence
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.green.shade900.withOpacity(0.8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.greenAccent.shade400, width: 1.2),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cloud_done, size: 14, color: Colors.greenAccent),
                SizedBox(width: 4),
                Text(
                  'Offline Aktif',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.greenAccent,
                  ),
                ),
              ],
            ),
          ),
          // Tombol Pengaturan Cepat (API Key / Basecamp)
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Pengaturan ORS API Key',
            onPressed: () => _showSettingsDialog(context, ref),
          ),
        ],
      ),

      // --- BODY: DAFTAR ANTREAN SERVIS ---
      body: dailyOrdersAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 12),
                Text(
                  'Gagal memuat data antrean:\n$error',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
        data: (orders) {
          if (orders.isEmpty) {
            return _buildEmptyState(context);
          }

          return ListView(
            padding: const EdgeInsets.only(
              top: 8,
              bottom: 110, // Ruang untuk sticky bottom button
            ),
            children: [
              // Visualisasi Mini Peta Rute & Titik Pelanggan
              RouteMapPreview(
                startLocation: startLocation,
                orders: orders,
                polylineGeometry: optimizationState.value?.polylineGeometry,
              ),

              const SizedBox(height: 6),

              // Daftar Kartu Antrean Pelanggan
              ...orders.map((order) => OrderCard(order: order)),
            ],
          );
        },
      ),

      // --- FLOATING ACTION BUTTON (TAMBAH ANTREAN) ---
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 72.0),
        child: FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OrderFormScreen()),
            );
          },
          backgroundColor: Colors.blue.shade900,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_location_alt, size: 22),
          label: const Text(
            'Order Baru',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ),

      // --- STICKY BOTTOM BAR: TOMBOL BESAR OPTIMASI RUTE ---
      bottomNavigationBar: dailyOrdersAsync.maybeWhen(
        data: (orders) => _buildStickyBottomBar(
          context,
          ref,
          orders,
          optimizationState,
          startLocation,
        ),
        orElse: () => const SizedBox.shrink(),
      ),
    );
  }

  /// Tampilan jika belum ada antrean
  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.alt_route,
              size: 80,
              color: Colors.blueGrey.shade300,
            ),
            const SizedBox(height: 16),
            const Text(
              'Belum Ada Antrean Hari Ini',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tekan tombol "Order Baru" di bawah untuk memasukkan pelanggan pertama Anda.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const OrderFormScreen()),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Tambah Servis Sekarang'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade900,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Sticky bottom bar dengan tombol raksasa
  Widget _buildStickyBottomBar(
    BuildContext context,
    WidgetRef ref,
    List<dynamic> orders,
    AsyncValue<dynamic> optimizationState,
    dynamic startLocation,
  ) {
    final isLoading = optimizationState.isLoading;
    final orderCount = orders.length;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Ringkasan info antrean
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$orderCount Pelanggan Siap Rute',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.black87,
                  ),
                ),
                Text(
                  'Basecamp: ${startLocation.latitude.toStringAsFixed(3)}, ${startLocation.longitude.toStringAsFixed(3)}',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Tombol Utama Raksasa: "OPTIMASI RUTE HARI INI"
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: isLoading ? null : () => _runOptimization(context, ref, orders),
                icon: isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : const Icon(Icons.bolt, color: Colors.white, size: 26),
                label: Text(
                  isLoading ? 'MENGKALKULASI RUTE TSP...' : '⚡ OPTIMASI RUTE HARI INI',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0039CB), // Biru gelap tegas
                  disabledBackgroundColor: Colors.grey.shade400,
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Eksekusi optimasi TSP menggunakan OpenRouteService
  Future<void> _runOptimization(
    BuildContext context,
    WidgetRef ref,
    List<dynamic> rawOrders,
  ) async {
    final orders = rawOrders.cast<dynamic>();
    if (orders.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Minimal dibutuhkan 2 antrean untuk mengkalkulasi urutan rute terdekat.',
          ),
        ),
      );
      return;
    }

    final startLocation = ref.read(technicianStartLocationProvider);
    final apiKey = ref.read(orsApiKeyProvider);

    try {
      final result = await ref
          .read(routeOptimizationControllerProvider.notifier)
          .calculateAndApplyOptimalRoute(
            startLocation: startLocation,
            orders: orders.cast(),
            apiKey: apiKey.isNotEmpty ? apiKey : null,
          );

      if (result != null && context.mounted) {
        final distanceKm = (result.totalDistanceMeters / 1000).toStringAsFixed(1);
        final durationMins = (result.totalDurationSeconds / 60).round();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.green.shade800,
            duration: const Duration(seconds: 4),
            content: Text(
              'Rute berhasil dioptimasi! Urutan disesuaikan.\nEst. Jarak: $distanceKm km | Waktu Tempuh: ~$durationMins menit.',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        );
      }
    } catch (e) {
      if (!context.mounted) return;

      // Tampilkan dialog peringatan ramah lapangan jika koneksi terputus
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.wifi_off, color: Colors.orange, size: 28),
              SizedBox(width: 8),
              Text('Optimasi Gagal'),
            ],
          ),
          content: Text('$e'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    }
  }

  /// Dialog pengaturan cepat ORS API Key & Titik Bengkel
  void _showSettingsDialog(BuildContext context, WidgetRef ref) {
    final currentKey = ref.read(orsApiKeyProvider);
    final textController = TextEditingController(text: currentKey);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pengaturan OpenRouteService'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masukkan token API OpenRouteService Anda untuk mengaktifkan kalkulasi TSP:',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: textController,
              decoration: const InputDecoration(
                labelText: 'ORS API Token',
                hintText: '5b3ce359708647509662b935...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              ref.read(orsApiKeyProvider.notifier).state = textController.text.trim();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('API Key berhasil disimpan!')),
              );
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }
}
