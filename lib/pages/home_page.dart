import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/notif_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
  }

  Future<void> _incrementCounter() async {
    try {
      final docRef = FirebaseFirestore.instance.collection('pbm_counter').doc('doc_utama');
      await docRef.set(
        {'value': FieldValue.increment(1)},
        SetOptions(merge: true),
      );
    } catch (e) {
      print("Error increment counter: $e");
    }
  }

  // Dialog untuk mengirim notifikasi ke user tertentu
  void _tampilkanDialogKirimNotif(String targetEmail, String targetToken) {
    TextEditingController pesanController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("Kirim Pesan ke $targetEmail"),
          content: TextField(
            controller: pesanController,
            decoration: const InputDecoration(hintText: "Ketik pesan Anda..."),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context); // Tutup dialog
                // Panggil method kirim notifikasi menggunakan FCM Token target
                await FirebaseNotificationService().kirimNotifikasiKePerangkat(
                  targetToken,
                  "Pesan dari ${FirebaseAuth.instance.currentUser?.email}",
                  pesanController.text,
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Notifikasi berhasil dikirim!")));
                }
              },
              child: const Text("Kirim"),
            )
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Beranda & Daftar User"),
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: _logout, tooltip: "Logout")
        ],
      ),
      body: Column(
        children: [
          // Bagian Atas: Counter Realtime (Sesuai Materi Awal)
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.blue.shade50,
            width: double.infinity,
            child: Column(
              children: [
                Text("Login sebagai: ${user?.email}", style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                const Text("Nilai Counter Real-time:", style: TextStyle(fontSize: 16)),
                StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance.collection('pbm_counter').doc('doc_utama').snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) return const CircularProgressIndicator();
                    if (snapshot.hasError) return const Text("Error membaca data");
                    
                    int currentValue = 0;
                    if (snapshot.hasData && snapshot.data!.exists) {
                      final data = snapshot.data!.data() as Map<String, dynamic>;
                      currentValue = data['value'] ?? 0;
                    }
                    return Text('$currentValue', style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold));
                  },
                ),
                ElevatedButton.icon(
                  onPressed: _incrementCounter,
                  icon: const Icon(Icons.add),
                  label: const Text("Tambah Nilai (Real-time Test)"),
                )
              ],
            ),
          ),

          // Bagian Bawah: Daftar Pengguna Lain untuk Kirim Notifikasi
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text("Klik email di bawah ini untuk kirim Notifikasi:", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('users').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text("Belum ada user lain."));

                final usersDocs = snapshot.data!.docs;
                return ListView.builder(
                  itemCount: usersDocs.length,
                  itemBuilder: (context, index) {
                    final data = usersDocs[index].data() as Map<String, dynamic>;
                    final targetEmail = data['email'] ?? 'Unknown';
                    final targetToken = data['fcmToken'] ?? '';
                    final uid = usersDocs[index].id;

                    // Jangan tampilkan diri sendiri di daftar
                    if (uid == user?.uid) return const SizedBox.shrink();

                    return ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.person)),
                      title: Text(targetEmail),
                      subtitle: Text(targetToken.isEmpty ? "Belum punya FCM Token" : "Siap menerima notifikasi"),
                      trailing: const Icon(Icons.send, color: Colors.blue),
                      onTap: () {
                        if (targetToken.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("User ini belum memiliki token notifikasi")));
                          return;
                        }
                        _tampilkanDialogKirimNotif(targetEmail, targetToken);
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
