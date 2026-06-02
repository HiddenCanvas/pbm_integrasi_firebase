import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  // Controller untuk membaca inputan teks dari user
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  
  bool _isLoading = false;

  // Method untuk melakukan proses pendaftaran (register) ke Firebase Authentication
  Future<void> _register() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Fungsi Firebase untuk membuat akun baru dengan email dan password
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      
      // Jika berhasil, kita tutup halaman register ini (pop)
      // StreamBuilder di main.dart otomatis akan mendeteksi login baru dan ke HomePage.
      if (mounted) {
        Navigator.pop(context);
      }
      
    } on FirebaseAuthException catch (e) {
      // Menangkap error khusus dari proses pembuatan akun
      String pesanError = "Terjadi kesalahan";
      if (e.code == 'weak-password') {
        pesanError = "Password terlalu lemah. Gunakan password yang lebih kuat.";
      } else if (e.code == 'email-already-in-use') {
        pesanError = "Email ini sudah terdaftar.";
      } else if (e.code == 'invalid-email') {
        pesanError = "Format email tidak valid.";
      } else {
        pesanError = e.message ?? pesanError;
      }

      // Menampilkan SnackBar error
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(pesanError), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Register Akun")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              "Buat Akun Baru",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 32),
            // Input Email
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: "Email",
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 16),
            // Input Password
            TextField(
              controller: _passwordController,
              decoration: const InputDecoration(
                labelText: "Password",
                border: OutlineInputBorder(),
              ),
              obscureText: true,
            ),
            const SizedBox(height: 24),
            // Tombol Register
            _isLoading 
              ? const CircularProgressIndicator()
              : ElevatedButton(
                  onPressed: _register,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    backgroundColor: Colors.green,
                  ),
                  child: const Text("Daftar Sekarang"),
                ),
          ],
        ),
      ),
    );
  }
}
