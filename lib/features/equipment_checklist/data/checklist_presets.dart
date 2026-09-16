import '../../orders/data/models/order_model.dart';

/// Template lokal (hardcoded fallback) untuk daftar peralatan bawaan teknisi
/// Berfungsi sebagai offline fallback instan jika Firestore template belum disinkronkan
class ChecklistPresets {
  ChecklistPresets._();

  static const Map<ServiceType, List<String>> _presets = {
    ServiceType.tvCrt: [
      'ESR Meter (Cek Elco kering in-circuit)',
      'Solder 40W/60W & Sedotan Timah (Atten/Suction)',
      'Multitester Analog (x10k probe) & Digital',
      'Elco Cadangan (100uF/400V, 47uF/160V, 1000uF/25V)',
      'Transistor Horizontal Cadangan (D2499 / D1885)',
      'Probe High Voltage / Flyback Tester',
      'Kabel Steker Servis Ber-Sekring (Anti-Anjlok)',
      'Resistor Fuse (0.47 Ohm, 1 Ohm, 2.2 Ohm 2W)',
    ],
    ServiceType.washingMachine: [
      'Modul PCB Universal Mesin Cuci 1 Tabung',
      'Multitester Digital (Cek impedansi kumparan dinamo)',
      'Tang Press & Skun Kabel Otomotif',
      'Kapasitor Motor Cadangan (10uF & 12uF / 450VAC)',
      'Water Level Pressure Sensor Cadangan',
      'Kunci T (Ukuran 8, 10, 12) & Kunci Pas',
      'Lem Silikon / Sealant Waterproof & Isolasi Bakar',
      'Belt / V-Belt Cadangan Mesin Cuci (M-19 s/d M-22)',
    ],
    ServiceType.audio: [
      'Osiloskop Handheld Mini (DSO / Cek cacat sinyal)',
      'Tone / Audio Signal Generator (1kHz Sine)',
      'Dummy Load 4 Ohm / 8 Ohm (100 Watt)',
      'Multitester Digital (Ukur DCO & Tegangan Bias)',
      'Transistor Final Cadangan (Toshiba 2SC5200 / 2SA1943)',
      'Pasta Pendingin (Thermal Paste) & Mika Isolator',
      'Kabel Jack Testing (RCA, Aux 3.5mm, Spikon)',
      'Bohlam Bohlam Seri 100W (Pengaman Short Driver)',
    ],
    ServiceType.pcbRepair: [
      'Solder Station Portable & Hot Air Blower Mini',
      'Fluks Solder Cair / Pasta No-Clean & Solder Wick',
      'Kaca Pembesar / Mikroskop Digital Portabel',
      'Alkohol Isopropil (IPA) 99% & Sikat ESD',
      'Pinset Presisi Anti-Statis (Lurus & Bengkok)',
      'Kawat Jumper Enamel (0.1mm)',
      'Komponen SMD Kit (Resistor, Kapasitor, Dioda M7)',
      'Lem UV Masking PCB & Senter Sinar UV',
    ],
    ServiceType.other: [
      'Set Obeng Presisi Multifungsi (Plus, Minus, Torx)',
      'Tang Potong, Tang Buaya, & Tang Lancip',
      'Multitester Digital Auto-ranging',
      'Solder Listrik Standar & Gulungan Timah 0.8mm',
      'Isolasi Listrik PVC & Heatshrink Tube',
      'Senter Kepala / Lampu Kerja LED Portabel',
    ],
  };

  /// Mengambil daftar nama alat berdasarkan jenis servis
  static List<String> getToolNames(ServiceType type) {
    return _presets[type] ?? _presets[ServiceType.other]!;
  }

  /// Menghasilkan List<EquipmentItem> lengkap siap pakai untuk dimasukkan ke OrderModel
  static List<EquipmentItem> getPresetChecklist(ServiceType type) {
    final toolNames = getToolNames(type);
    return toolNames.asMap().entries.map((entry) {
      final index = entry.key;
      final name = entry.value;
      return EquipmentItem(
        itemId: 'preset_${type.name}_$index',
        name: name,
        isChecked: false,
      );
    }).toList();
  }
}
