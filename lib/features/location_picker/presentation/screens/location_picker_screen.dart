import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Provider tile kustom berbasis CachedNetworkImage untuk offline tile-caching
/// Menyimpan tile peta OpenStreetMap ke disk lokal sehingga tetap tampil di area blank spot
class CachedTileProvider extends TileProvider {
  const CachedTileProvider();

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    final url = getTileUrl(coordinates, options);
    return CachedNetworkImageProvider(
      url,
      headers: const {'User-Agent': 'com.matrixrouter.app'},
    );
  }
}

class LocationPickerScreen extends StatefulWidget {
  final LatLng? initialLocation;

  const LocationPickerScreen({
    super.key,
    this.initialLocation,
  });

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  // Fallback default: Lereng Barat Gunung Lawu
  static const LatLng _defaultFallbackLocation = LatLng(-7.6298, 111.1754);

  late final MapController _mapController;
  late LatLng _currentCenter;
  bool _isLoadingGps = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _currentCenter = widget.initialLocation ?? _defaultFallbackLocation;
    _fetchGpsLocationIfAvailable();
  }

  /// Mengambil lokasi GPS teknisi saat ini sebagai titik awal (jika diizinkan)
  Future<void> _fetchGpsLocationIfAvailable() async {
    if (widget.initialLocation != null) return;

    setState(() => _isLoadingGps = true);

    try {
      final isServiceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!isServiceEnabled) return;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }

      if (permission == LocationPermission.deniedForever) return;

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 5),
      );

      final gpsLocation = LatLng(position.latitude, position.longitude);
      setState(() {
        _currentCenter = gpsLocation;
      });
      _mapController.move(gpsLocation, 16.0);
    } catch (_) {
      // Jika GPS gagal / timeout di pegunungan, gunakan fallback Lawu secara silent
    } finally {
      if (mounted) {
        setState(() => _isLoadingGps = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Tentukan Titik Rumah Pelanggan',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        backgroundColor: Colors.blueGrey.shade900,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          // 1. Peta Interaktif Leaflet (flutter_map)
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentCenter,
              initialZoom: 15.0,
              minZoom: 5.0,
              maxZoom: 18.0,
              // Update koordinat tengah saat user menggeser peta
              onPositionChanged: (camera, hasGesture) {
                if (hasGesture) {
                  setState(() {
                    _currentCenter = camera.center;
                  });
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.matrixrouter.app',
                tileProvider: const CachedTileProvider(),
                errorTileCallback: (tile, error, stackTrace) {
                  // Mencegah crash jika tile gagal di-download saat offline
                },
              ),
            ],
          ),

          // 2. Pin Marker Statis Tepat di Tengah Layar
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 40.0), // Offset agar ujung jarum pin pas di tengah
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.8),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Lokasi Pelanggan',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.location_on,
                    size: 48,
                    color: Colors.redAccent,
                  ),
                ],
              ),
            ),
          ),

          // 3. Card Koordinat Realtime di Atas
          Positioned(
            top: 14,
            left: 14,
            right: 14,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.95),
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ],
                border: Border.all(color: Colors.blue.shade800, width: 1.5),
              ),
              child: Row(
                children: [
                  const Icon(Icons.my_location, color: Colors.blueAccent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Geser peta agar ujung pin tepat di lokasi:',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                        Text(
                          'Lat: ${_currentCenter.latitude.toStringAsFixed(5)}, Lng: ${_currentCenter.longitude.toStringAsFixed(5)}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Colors.blue.shade900,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 4. Tombol Re-center GPS di Kanan Bawah
          Positioned(
            bottom: 96,
            right: 16,
            child: FloatingActionButton(
              heroTag: 'recenter_gps',
              mini: true,
              backgroundColor: Colors.white,
              foregroundColor: Colors.blue.shade900,
              onPressed: _fetchGpsLocationIfAvailable,
              child: _isLoadingGps
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.gps_fixed),
            ),
          ),

          // 5. Tombol Raksasa: "PILIH TITIK INI"
          Positioned(
            bottom: 20,
            left: 16,
            right: 16,
            child: SizedBox(
              height: 56,
              child: ElevatedButton.icon(
                onPressed: () {
                  // Kembalikan koordinat terpilih ke layar form
                  Navigator.pop(context, _currentCenter);
                },
                icon: const Icon(Icons.check_circle, color: Colors.white, size: 24),
                label: const Text(
                  'PILIH TITIK INI',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0039CB),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
