import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Provider singleton untuk AppIntentsService
final appIntentsServiceProvider = Provider<AppIntentsService>((ref) {
  return AppIntentsService();
});

class AppIntentsService {
  /// Membuka aplikasi Google Maps langsung ke mode navigasi belokan demi belokan (Turn-by-Turn)
  /// Sangat optimal untuk teknisi: jika maps area Lawu sudah diunduh offline di Google Maps,
  /// navigasi GPS tetap berjalan normal tanpa koneksi internet.
  Future<bool> launchGoogleMapsNavigation({
    required double latitude,
    required double longitude,
  }) async {
    // 1. Android Intent URI resmi untuk navigasi berkendara (driving mode)
    final androidNavigationUri = Uri.parse(
      'google.navigation:q=$latitude,$longitude&mode=d',
    );

    // 2. Fallback Web/Universal URI jika intent native tidak dapat dipanggil
    final fallbackWebUri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$latitude,$longitude&travelmode=driving',
    );

    try {
      if (await canLaunchUrl(androidNavigationUri)) {
        return await launchUrl(
          androidNavigationUri,
          mode: LaunchMode.externalApplication,
        );
      } else if (await canLaunchUrl(fallbackWebUri)) {
        return await launchUrl(
          fallbackWebUri,
          mode: LaunchMode.externalApplication,
        );
      } else {
        return false;
      }
    } catch (e) {
      // Jika terjadi error saat mencoba membuka URI intent
      return await launchUrl(
        fallbackWebUri,
        mode: LaunchMode.externalApplication,
      );
    }
  }

  /// Membuka aplikasi WhatsApp dengan nomor tujuan dan pesan yang sudah terisi otomatis
  Future<bool> launchWhatsAppChat({
    required String rawPhoneNumber,
    required String message,
  }) async {
    final sanitizedPhone = sanitizeIndonesianPhoneNumber(rawPhoneNumber);
    final encodedText = Uri.encodeComponent(message);

    // 1. WhatsApp Native URL Scheme
    final nativeWhatsappUri = Uri.parse(
      'whatsapp://send?phone=$sanitizedPhone&text=$encodedText',
    );

    // 2. Fallback Universal Link (wa.me)
    final webWhatsappUri = Uri.parse(
      'https://wa.me/$sanitizedPhone?text=$encodedText',
    );

    try {
      if (await canLaunchUrl(nativeWhatsappUri)) {
        return await launchUrl(
          nativeWhatsappUri,
          mode: LaunchMode.externalApplication,
        );
      } else if (await canLaunchUrl(webWhatsappUri)) {
        return await launchUrl(
          webWhatsappUri,
          mode: LaunchMode.externalApplication,
        );
      } else {
        return false;
      }
    } catch (e) {
      return await launchUrl(
        webWhatsappUri,
        mode: LaunchMode.externalApplication,
      );
    }
  }

  /// Helper untuk membersihkan dan menstandarkan format nomor HP Indonesia ke format internasional (62xxx)
  String sanitizeIndonesianPhoneNumber(String input) {
    // Hapus karakter non-digit (spasi, strip, tanda kurung)
    String cleaned = input.replaceAll(RegExp(r'\D'), '');

    if (cleaned.startsWith('0')) {
      // 0812xxx -> 62812xxx
      cleaned = '62${cleaned.substring(1)}';
    } else if (cleaned.startsWith('8')) {
      // 812xxx -> 62812xxx
      cleaned = '62$cleaned';
    } else if (cleaned.startsWith('62')) {
      // Tetap 62xxx
    }

    return cleaned;
  }

  /// Template pesan siap pakai untuk teknisi yang sedang menuju ke lokasi
  String createHeadingToLocationMessage({
    required String customerName,
    required String serviceTypeName,
    String? etaMinutes,
  }) {
    final etaClause = etaMinutes != null && etaMinutes.isNotEmpty
        ? ' (estimasi tiba sekitar $etaMinutes menit)'
        : '';

    return 'Halo Bapak/Ibu $customerName, saya teknisi Matrix Router sedang dalam perjalanan menuju lokasi Anda untuk pengerjaan servis *$serviceTypeName*$etaClause. Mohon pastikan unit siap dicek. Terima kasih.';
  }
}
