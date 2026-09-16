import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers.dart';
import '../../orders/data/models/order_model.dart';

/// Card antrean servis individual
/// Didesain khusus dengan kontras tinggi, teks tegas, dan tombol ekstra besar
/// agar nyaman ditekan teknisi di lapangan / outdoor.
class OrderCard extends ConsumerWidget {
  final OrderModel order;

  const OrderCard({
    super.key,
    required this.order,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isCompleted = order.status == OrderStatus.completed;

    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isCompleted
              ? Colors.green.shade400
              : (order.routeOrderIndex != null
                  ? Colors.blue.shade300
                  : Colors.grey.shade300),
          width: 1.8,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- BARIS HEADER: Urutan Rute, Nama, & Status ---
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Badge Urutan Rute TSP (Jika sudah dihitung)
                if (order.routeOrderIndex != null)
                  Container(
                    margin: const EdgeInsets.only(right: 12),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade800,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '#${order.routeOrderIndex}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),

                // Nama Pelanggan & Nomor HP
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.customerName,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          decoration:
                              isCompleted ? TextDecoration.lineThrough : null,
                          color: isCompleted ? Colors.grey.shade600 : Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        order.phoneNumber,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),

                // Badge Jenis Servis
                _buildServiceBadge(order.serviceType),
              ],
            ),

            const SizedBox(height: 10),

            // --- INFORMASI LOKASI & PATOKAN ---
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on, size: 18, color: Colors.redAccent),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    order.location.addressDetail ??
                        'Koordinat: ${order.location.latitude.toStringAsFixed(4)}, ${order.location.longitude.toStringAsFixed(4)}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
            if (order.location.landmark != null &&
                order.location.landmark!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(left: 22),
                child: Text(
                  'Patokan: ${order.location.landmark}',
                  style: TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: Colors.grey.shade700,
                  ),
                ),
              ),
            ],

            // --- CATATAN KERUSAKAN ---
            if (order.notes != null && order.notes!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: Text(
                  'Keluhan: ${order.notes}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 12),

            // --- SMART EQUIPMENT CHECKLIST (EXPANDABLE) ---
            _buildChecklistSection(context, ref),

            const SizedBox(height: 14),

            // --- TOMBOL AKSI UTAMA BESAR SEJAJAR ---
            Row(
              children: [
                // 1. Tombol Navigasi Google Maps
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final success = await ref
                          .read(appIntentsServiceProvider)
                          .launchGoogleMapsNavigation(
                            latitude: order.location.latitude,
                            longitude: order.location.longitude,
                          );
                      if (!success && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Gagal membuka Google Maps. Pastikan aplikasi Google Maps terpasang.',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.navigation, color: Colors.white, size: 20),
                    label: const Text(
                      'Mulai Jalan',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1976D2), // Biru Navigasi
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 2,
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // 2. Tombol WhatsApp Pre-filled
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final message = ref
                          .read(appIntentsServiceProvider)
                          .createHeadingToLocationMessage(
                            customerName: order.customerName,
                            serviceTypeName: order.serviceType.displayName,
                          );

                      final success = await ref
                          .read(appIntentsServiceProvider)
                          .launchWhatsAppChat(
                            rawPhoneNumber: order.phoneNumber,
                            message: message,
                          );

                      if (!success && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Gagal membuka WhatsApp. Pastikan aplikasi WhatsApp terpasang.',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.chat, color: Colors.white, size: 20),
                    label: const Text(
                      'Kabari WA',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF25D366), // Hijau WA
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 2,
                    ),
                  ),
                ),
              ],
            ),

            // Opsi Tandai Selesai / Toggle Status
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _toggleOrderStatus(ref),
                icon: Icon(
                  isCompleted ? Icons.undo : Icons.check_circle_outline,
                  size: 18,
                  color: isCompleted ? Colors.orange.shade800 : Colors.green.shade800,
                ),
                label: Text(
                  isCompleted ? 'Batalkan Status Selesai' : 'Tandai Servis Selesai',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: isCompleted
                        ? Colors.orange.shade800
                        : Colors.green.shade800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Badge kategori jenis servis dengan warna kontras
  Widget _buildServiceBadge(ServiceType type) {
    Color bg;
    Color text = Colors.white;

    switch (type) {
      case ServiceType.tvCrt:
        bg = const Color(0xFFD32F2F); // Merah tegas
        break;
      case ServiceType.washingMachine:
        bg = const Color(0xFF0288D1); // Biru mesin
        break;
      case ServiceType.audio:
        bg = const Color(0xFF7B1FA2); // Ungu sound system
        break;
      case ServiceType.pcbRepair:
        bg = const Color(0xFFE65100); // Oranye solder
        break;
      case ServiceType.other:
        bg = const Color(0xFF455A64); // Abu-abu gelap
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        type.displayName,
        style: TextStyle(
          color: text,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  /// Bagian checklist alat bawaan (dapat dilipat agar hemat ruang layar)
  Widget _buildChecklistSection(BuildContext context, WidgetRef ref) {
    final checklist = order.equipmentChecklist;
    if (checklist.isEmpty) return const SizedBox.shrink();

    final checkedCount = checklist.where((e) => e.isChecked).length;
    final totalCount = checklist.length;
    final allChecked = checkedCount == totalCount;

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: allChecked ? Colors.green.shade300 : Colors.grey.shade300,
          ),
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
          dense: true,
          leading: Icon(
            allChecked ? Icons.task_alt : Icons.checklist,
            color: allChecked ? Colors.green.shade700 : Colors.blueGrey,
          ),
          title: Text(
            'Checklist Alat Bawaan ($checkedCount/$totalCount Siap)',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: allChecked ? Colors.green.shade800 : Colors.black87,
            ),
          ),
          children: [
            const Divider(height: 1),
            ...checklist.map((item) {
              return CheckboxListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                value: item.isChecked,
                title: Text(
                  item.name,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    decoration: item.isChecked
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                    color: item.isChecked ? Colors.grey : Colors.black87,
                  ),
                ),
                onChanged: (bool? newValue) {
                  if (newValue == null || order.id == null) return;
                  final updatedList = checklist.map((e) {
                    if (e.itemId == item.itemId) {
                      return e.copyWith(isChecked: newValue);
                    }
                    return e;
                  }).toList();

                  ref
                      .read(firestoreServiceProvider)
                      .updateEquipmentChecklist(order.id!, updatedList);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  /// Toggle status order antara COMPLETED dan QUEUED
  void _toggleOrderStatus(WidgetRef ref) {
    if (order.id == null) return;

    final newStatus = order.status == OrderStatus.completed
        ? OrderStatus.queued
        : OrderStatus.completed;

    ref.read(firestoreServiceProvider).updateOrder(
          order.copyWith(status: newStatus),
        );
  }
}
