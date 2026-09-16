import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/providers.dart';
import '../../../equipment_checklist/data/checklist_presets.dart';
import '../../../location_picker/presentation/screens/location_picker_screen.dart';
import '../../orders/data/models/order_model.dart';

class OrderFormScreen extends ConsumerStatefulWidget {
  const OrderFormScreen({super.key});

  @override
  ConsumerState<OrderFormScreen> createState() => _OrderFormScreenState();
}

class _OrderFormScreenState extends ConsumerState<OrderFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _landmarkController = TextEditingController();
  final _notesController = TextEditingController();

  ServiceType _selectedServiceType = ServiceType.tvCrt;
  bool _isLoading = false;

  // Default koordinat sementara (Lereng Gunung Lawu)
  double _selectedLat = -7.6321;
  double _selectedLng = 111.1850;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _landmarkController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Ambil preview alat otomatis yang akan dibawa
    final previewTools = ChecklistPresets.getToolNames(_selectedServiceType);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Input Antrean Servis',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.blueGrey.shade900,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- 1. DATA PELANGGAN ---
              _buildSectionTitle('1. Data Pelanggan'),
              const SizedBox(height: 8),

              TextFormField(
                controller: _nameController,
                style: const TextStyle(fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  labelText: 'Nama Pelanggan *',
                  hintText: 'Misal: Pak Sukardi',
                  prefixIcon: const Icon(Icons.person),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama pelanggan wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                style: const TextStyle(fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  labelText: 'Nomor WhatsApp *',
                  hintText: '081234567890',
                  prefixIcon: const Icon(Icons.phone),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nomor WhatsApp wajib diisi';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

              // --- 2. PILIH JENIS SERVIS ---
              _buildSectionTitle('2. Jenis Perangkat / Servis'),
              const SizedBox(height: 8),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ServiceType.values.map((type) {
                  final isSelected = _selectedServiceType == type;
                  return ChoiceChip(
                    label: Text(
                      type.displayName,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isSelected ? Colors.white : Colors.black87,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: Colors.blue.shade800,
                    backgroundColor: Colors.grey.shade200,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    onSelected: (bool selected) {
                      if (selected) {
                        setState(() {
                          _selectedServiceType = type;
                        });
                      }
                    },
                  );
                }).toList(),
              ),

              const SizedBox(height: 12),

              // Preview Auto-Checklist
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.auto_fix_high,
                            size: 18, color: Colors.blue.shade800),
                        const SizedBox(width: 6),
                        Text(
                          'Alat Bawaan Otomatis (${previewTools.length} alat):',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Colors.blue.shade900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      previewTools.take(3).join(', ') +
                          (previewTools.length > 3 ? ', dan lainnya...' : ''),
                      style: const TextStyle(fontSize: 12, color: Colors.black87),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // --- 3. DROP PIN LOKASI INTERAKTIF (LEAFLET / FLUTTER_MAP) ---
              _buildSectionTitle('3. Koordinat & Alamat Rumah'),
              const SizedBox(height: 8),

              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.blue.shade800,
                    width: 2.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.shade100.withOpacity(0.5),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.pin_drop,
                            color: Colors.redAccent,
                            size: 30,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Text(
                                    'Titik Koordinat Terkunci',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(
                                    Icons.check_circle,
                                    size: 16,
                                    color: Colors.green.shade700,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${_selectedLat.toStringAsFixed(6)}, ${_selectedLng.toStringAsFixed(6)}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.blue.shade900,
                                  fontFamily: 'monospace',
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final picked = await Navigator.push<LatLng>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => LocationPickerScreen(
                                initialLocation: LatLng(_selectedLat, _selectedLng),
                              ),
                            ),
                          );

                          if (picked != null) {
                            setState(() {
                              _selectedLat = picked.latitude;
                              _selectedLng = picked.longitude;
                            });

                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: Colors.blue.shade900,
                                  duration: const Duration(seconds: 2),
                                  content: Text(
                                    'Titik koordinat berhasil dikunci: ${_selectedLat.toStringAsFixed(5)}, ${_selectedLng.toStringAsFixed(5)}',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                              );
                            }
                          }
                        },
                        icon: const Icon(Icons.map_outlined, color: Colors.white, size: 20),
                        label: const Text(
                          'BUKA PETA & TENTUKAN PIN',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue.shade800,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: _addressController,
                decoration: InputDecoration(
                  labelText: 'Detail Alamat / Dusun / RT/RW',
                  hintText: 'Dsn. Candi, RT 02 / RW 01',
                  prefixIcon: const Icon(Icons.home),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _landmarkController,
                decoration: InputDecoration(
                  labelText: 'Patokan Lokasi (Penting di Lereng)',
                  hintText: 'Dekat gardu PLN / Jembatan bambu',
                  prefixIcon: const Icon(Icons.flag),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Keluhan / Catatan Tambahan',
                  hintText: 'Gambar menyempit atas bawah, suara ada',
                  prefixIcon: const Icon(Icons.note_alt),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // --- 4. TOMBOL SIMPAN UTAMA ---
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _saveOrder,
                  icon: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Icon(Icons.save, color: Colors.white),
                  label: Text(
                    _isLoading ? 'Menyimpan...' : 'SIMPAN KE ANTREAN',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade900,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 3,
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: Colors.black87,
      ),
    );
  }

  Future<void> _saveOrder() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

      // 1. Buat checklist alat bawaan otomatis sesuai jenis servis
      final presetEquipment =
          ChecklistPresets.getPresetChecklist(_selectedServiceType);

      // 2. Bangun objek OrderModel
      final newOrder = OrderModel(
        customerName: _nameController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
        serviceType: _selectedServiceType,
        location: OrderLocation(
          latitude: _selectedLat,
          longitude: _selectedLng,
          addressDetail: _addressController.text.trim().isNotEmpty
              ? _addressController.text.trim()
              : null,
          landmark: _landmarkController.text.trim().isNotEmpty
              ? _landmarkController.text.trim()
              : null,
        ),
        equipmentChecklist: presetEquipment,
        status: OrderStatus.queued,
        notes: _notesController.text.trim().isNotEmpty
            ? _notesController.text.trim()
            : null,
        scheduledDate: todayStr,
      );

      // 3. Simpan ke Firestore (langsung masuk cache lokal jika offline)
      await ref.read(firestoreServiceProvider).addOrder(newOrder);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.green.shade800,
            content: Text(
              'Antrean untuk "${newOrder.customerName}" berhasil ditambahkan!',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red.shade800,
            content: Text('Gagal menyimpan antrean: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
