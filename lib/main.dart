import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'services/notif_service.dart';
import 'pages/login_page.dart';
import 'pages/register_page.dart';
import 'pages/home_page.dart';

// Key global untuk memanggil SnackBar dari mana saja (khususnya untuk FOREGROUND FCM)
final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

void main() async {
  // Wajib dipanggil sebelum Firebase.initializeApp()
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inisialisasi Firebase App
  await Firebase.initializeApp();
  
  // Inisialisasi Push Notification dari class yang sudah kita buat
  FirebaseNotificationService notifService = FirebaseNotificationService();
  await notifService.inisialisasiNotifikasi();

  // Menambahkan listener tambahan di main.dart khusus untuk menampilkan SnackBar di FOREGROUND
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    if (message.notification != null) {
      scaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text("Notifikasi Baru: ${message.notification?.title} - ${message.notification?.body}"),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  });

  // Jalankan aplikasi utama
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Praktikum PBM Firebase',
      scaffoldMessengerKey: scaffoldMessengerKey, // Mendaftarkan GlobalKey
      theme: ThemeData(primarySwatch: Colors.blue),
      // Kita gunakan StreamBuilder untuk mengecek apakah user sudah login atau belum.
      // Jika sudah (snapshot ada datanya), langsung ke HomePage.
      // Jika belum, arahkan ke LoginPage.
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasData) {
            return const HomePage();
          }
          return const LoginPage();
        },
      ),
      // Definisi routing halaman jika dibutuhkan menggunakan Navigator.pushNamed
      routes: {
        '/login': (context) => const LoginPage(),
        '/register': (context) => const RegisterPage(),
        '/home': (context) => const HomePage(),
      },
    );
  }
}
