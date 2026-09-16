import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../location_picker/presentation/screens/location_picker_screen.dart';
import '../../../orders/data/models/order_model.dart';

/// Widget visualisasi mini-peta untuk pratinjau rute teroptimasi
/// Menampilkan titik awal (Bengkel), titik-titik pelanggan berurutan (1, 2, 3...),
/// dan garis geometri rute riil (polyline) dari server ORS.
class RouteMapPreview extends StatefulWidget {
  final LatLng startLocation;
  final List<OrderModel> orders;
  final String? polylineGeometry;
  final double height;

  const RouteMapPreview({
    super.key,
    required this.startLocation,
    required this.orders,
    this.polylineGeometry,
    this.height = 260.0,
  });

  @override
  State<RouteMapPreview> createState() => _RouteMapPreviewState();
}

class _RouteMapPreviewState extends State<RouteMapPreview> {
  late final MapController _mapController;
  List<LatLng> _routePoints = [];

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _prepareRouteGeometry();
  }

  @override
  void didUpdateWidget(covariant RouteMapPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.polylineGeometry != widget.polylineGeometry ||
        oldWidget.orders.length != widget.orders.length) {
      _prepareRouteGeometry();
    }
  }

  /// Memproses geometri polyline dari ORS atau membuat garis hubung fallback
  void _prepareRouteGeometry() {
    if (widget.polylineGeometry != null &&
        widget.polylineGeometry!.trim().isNotEmpty) {
      try {
        _routePoints = _decodePolyline(widget.polylineGeometry!);
        return;
      } catch (_) {
        // Fallback jika decode polyline gagal
      }
    }

    // Fallback: hubungkan titik awal ke masing-masing order sesuai urutan
    final sortedOrders = List<OrderModel>.from(widget.orders);
    sortedOrders.sort((a, b) {
      final indexA = a.routeOrderIndex ?? 999;
      final indexB = b.routeOrderIndex ?? 999;
      return indexA.compareTo(indexB);
    });

    _routePoints = [
      widget.startLocation,
      ...sortedOrders.map((o) => LatLng(o.location.latitude, o.location.longitude)),
    ];
  }

  /// Algoritma resmi Google Encoded Polyline Decoder (presisi 1e5 / standar ORS)
  List<LatLng> _decodePolyline(String encoded) {
    final List<LatLng> points = [];
    int index = 0, len = encoded.length;
    int lat = 0, lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(LatLng(lat / 1e5, lng / 1e5));
    }
    return points;
  }

  @override
  Widget build(BuildContext context) {
    final allPoints = [
      widget.startLocation,
      ...widget.orders.map((e) => LatLng(e.location.latitude, e.location.longitude)),
    ];

    final bounds = allPoints.isNotEmpty ? LatLngBounds.fromPoints(allPoints) : null;

    return Container(
      height: widget.height,
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blueGrey.shade800, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: widget.startLocation,
              initialZoom: 13.0,
              initialCameraFit: bounds != null
                  ? CameraFit.bounds(
                      bounds: bounds,
                      padding: const EdgeInsets.all(32),
                    )
                  : null,
            ),
            children: [
              // 1. TileLayer OpenStreetMap dengan Offline Disk Cache
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.matrixrouter.app',
                tileProvider: const CachedTileProvider(),
                errorTileCallback: (tile, error, stackTrace) {},
              ),

              // 2. Garis Rute (Polyline) Berwarna Biru Tebal
              if (_routePoints.length >= 2)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      color: const Color(0xFF0039CB), // Biru gelap tajam
                      strokeWidth: 5.0,
                    ),
                  ],
                ),

              // 3. Titik-Titik Marker (Start Bengkel & Pelanggan)
              MarkerLayer(
                markers: [
                  // Marker Titik Keberangkatan / Bengkel
                  Marker(
                    point: widget.startLocation,
                    width: 44,
                    height: 44,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: const [
                          BoxShadow(color: Colors.black45, blurRadius: 4),
                        ],
                      ),
                      child: const Icon(
                        Icons.home_repair_service,
                        color: Colors.amberAccent,
                        size: 24,
                      ),
                    ),
                  ),

                  // Marker Pelanggan dengan Angka Urutan
                  ...widget.orders.map((order) {
                    final position = LatLng(
                      order.location.latitude,
                      order.location.longitude,
                    );
                    final orderIndex = order.routeOrderIndex;
                    final isCompleted = order.status == OrderStatus.completed;

                    return Marker(
                      point: position,
                      width: 36,
                      height: 36,
                      child: Container(
                        decoration: BoxDecoration(
                          color: isCompleted
                              ? Colors.green.shade700
                              : (orderIndex != null
                                  ? Colors.blue.shade800
                                  : Colors.red.shade700),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: const [
                            BoxShadow(color: Colors.black38, blurRadius: 4),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            orderIndex != null ? '$orderIndex' : '•',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ],
          ),

          // Label Overlay Mini di Pojok Kiri Atas
          Positioned(
            top: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.75),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.route, color: Colors.cyanAccent, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    'Peta Rute (${widget.orders.length} Titik)',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Tombol Re-Center Fit Bounds di Pojok Kanan Bawah
          if (bounds != null)
            Positioned(
              bottom: 8,
              right: 8,
              child: FloatingActionButton(
                heroTag: 'recenter_route_bounds',
                mini: true,
                backgroundColor: Colors.white.withOpacity(0.9),
                foregroundColor: Colors.blue.shade900,
                onPressed: () {
                  _mapController.fitCamera(
                    CameraFit.bounds(
                      bounds: bounds,
                      padding: const EdgeInsets.all(32),
                    ),
                  );
                },
                child: const Icon(Icons.crop_free, size: 20),
              ),
            ),
        ],
      ),
    );
  }
}
