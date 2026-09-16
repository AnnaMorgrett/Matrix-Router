import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/orders/presentation/screens/order_queue_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi Firebase (jika google-services.json sudah dikonfigurasi)
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Catatan: Firebase belum dikonfigurasi penuh atau berjalan dalam mode testing: $e');
  }

  runApp(
    const ProviderScope(
      child: MatrixRouterApp(),
    ),
  );
}

class MatrixRouterApp extends StatelessWidget {
  const MatrixRouterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Matrix Router',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0039CB),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F6F9),
        cardTheme: const CardTheme(
          color: Colors.white,
          elevation: 2,
        ),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
        ),
      ),
      home: const OrderQueueScreen(),
    );
  }
}
