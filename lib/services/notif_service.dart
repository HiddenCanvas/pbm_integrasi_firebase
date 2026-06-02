import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<void> onBackgroundMessage(RemoteMessage message) async {
  print("Notifikasi diterima di BACKGROUND: ${message.notification?.title}");
}

class FirebaseNotificationService {
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  // PENTING: Untuk percobaan pengiriman antar device (tanpa backend/Cloud Function),
  // kita menggunakan Legacy FCM API. Anda harus mengisi SERVER_KEY_FCM di bawah ini.
  // Cara dapatkan Server Key: Firebase Console > Project Settings > Cloud Messaging >
  // Cloud Messaging API (Legacy) -> Enable -> copy Server Key-nya.
  final String _serverKey = "MASUKKAN_SERVER_KEY_FIREBASE_ANDA_DI_SINI";

  Future<void> inisialisasiNotifikasi() async {
    // 1. Minta izin ke pengguna
    NotificationSettings settings = await _firebaseMessaging.requestPermission(
      alert: true, badge: true, sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print('User telah memberikan izin notifikasi');
    }

    // 2. Ambil token FCM perangkat ini
    try {
      String? fcmToken = await _firebaseMessaging.getToken();
      print("========== FCM TOKEN ==========");
      print(fcmToken);
      print("===============================");
      
      // Jika user sudah login, simpan token ini ke Firestore agar device lain bisa mengirim ke sini
      if (fcmToken != null && FirebaseAuth.instance.currentUser != null) {
        await simpanTokenKeFirestore(fcmToken);
      }
    } catch (e) {
      print("Gagal mengambil FCM Token: $e");
    }

    // 3. Panggil method setup untuk menangani setiap kondisi notifikasi
    setupNotificationHandlers();
  }

  // Method untuk menyimpan token perangkat ini ke Firestore
  Future<void> simpanTokenKeFirestore(String token) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'email': user.email,
        'fcmToken': token,
        'lastUpdate': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)); // Merge agar tidak menimpa data lain jika ada
    }
  }

  
  // Method untuk mengirim notifikasi DARI Perangkat A KE Perangkat B
  Future<void> kirimNotifikasiKePerangkat(String targetToken, String title, String body) async {
    try {
      final response = await http.post(
        Uri.parse('https://fcm.googleapis.com/fcm/send'),
        headers: <String, String>{
          'Content-Type': 'application/json',
          'Authorization': 'key=$_serverKey', // Menggunakan Server Key
        },
        body: jsonEncode(
          <String, dynamic>{
            'notification': <String, dynamic>{
              'body': body,
              'title': title,
            },
            'priority': 'high',
            'data': <String, dynamic>{
              'click_action': 'FLUTTER_NOTIFICATION_CLICK',
              'status': 'done'
            },
            'to': targetToken, // Token spesifik dari Perangkat B
          },
        ),
      );

      if (response.statusCode == 200) {
        print("Berhasil mengirim notifikasi ke Perangkat B!");
      } else {
        print("Gagal mengirim notifikasi. Error: ${response.body}");
      }
    } catch (e) {
      print("Terjadi kesalahan saat kirim notifikasi: $e");
    }
  }

  void setupNotificationHandlers() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('Pesan diterima di FOREGROUND: ${message.notification?.title}');
    });
    FirebaseMessaging.onBackgroundMessage(onBackgroundMessage);
    FirebaseMessaging.instance.getInitialMessage().then((RemoteMessage? message) {
      if (message != null) {
        print("Aplikasi dibuka dari state TERMINATED: ${message.notification?.title}");
      }
    });
  }
}
