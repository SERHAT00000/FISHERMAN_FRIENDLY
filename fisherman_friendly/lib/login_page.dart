import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'register_page.dart';
import 'fish_recognition_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _passController = TextEditingController();
  bool isLoading = false;
  bool _isPasswordVisible = false;

  // --- ŞİFRE SIFIRLAMA ---
  Future<void> _resetPassword() async {
    if (_emailController.text.trim().isEmpty) {
      _showError("Lütfen önce e-posta adresinizi yazın.");
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: _emailController.text.trim(),
      );
      _showSuccess("Şifre sıfırlama bağlantısı gönderildi!");
    } catch (e) {
      _showError("Hata: ${e.toString()}");
    }
  }

  // --- GOOGLE GİRİŞ ---
  Future<void> _signInWithGoogle() async {
    setState(() => isLoading = true);
    try {
      debugPrint("Google Sign-In başlatılıyor...");
      final GoogleSignIn googleSignIn = GoogleSignIn();
      
      // Önce mevcut oturumu temizle
      await googleSignIn.signOut();
      
      debugPrint("Google hesap seçici açılıyor...");
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      
      if (googleUser == null) {
        debugPrint("Kullanıcı Google girişi iptal etti.");
        setState(() => isLoading = false);
        return;
      }
      
      debugPrint("Google kullanıcısı seçildi: ${googleUser.email}");
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      
      debugPrint("Google token alındı, Firebase'e gönderiliyor...");
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      await FirebaseAuth.instance.signInWithCredential(credential);
      debugPrint("Firebase girişi başarılı!");
      // Manuel yönlendirme
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const FishRecognitionPage()),
        );
      }
    } catch (e, stackTrace) {
      debugPrint("Google Giriş Hatası: $e");
      debugPrint("Stack Trace: $stackTrace");
      _showError("Google Giriş Hatası: $e");
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  // --- GİRİŞ YAP ---
  void _login() async {
    if (_emailController.text.isEmpty || _passController.text.isEmpty) {
      _showError("Lütfen tüm alanları doldurun.");
      return;
    }
    setState(() => isLoading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passController.text.trim(),
      );
      // Manuel yönlendirme
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const FishRecognitionPage()),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'wrong-password') {
        _showError("Hatalı e-posta veya şifre.");
      } else {
        _showError(e.message ?? "Giriş yapılamadı.");
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _showError(String msg) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  void _showSuccess(String msg) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.green));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHeader(),
            Padding(
              padding: const EdgeInsets.all(25),
              child: Column(
                children: [
                  _buildTextField(_emailController, "E-posta", Icons.email),
                  const SizedBox(height: 15),
                  _buildPasswordField(),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _resetPassword,
                      child: const Text("Şifremi Unuttum"),
                    ),
                  ),
                  const SizedBox(height: 20),
                  isLoading
                      ? const CircularProgressIndicator()
                      : SizedBox(
                          width: double.infinity,
                          height: 55,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1A6B6B),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                            onPressed: _login,
                            child: const Text(
                              "GİRİŞ YAP",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                  const SizedBox(height: 20),
                  const Text("veya", style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 55),
                      side: const BorderSide(color: Color(0xFF1A6B6B)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    icon: const Icon(Icons.g_mobiledata, size: 30),
                    label: const Text("Google ile Devam Et"),
                    onPressed: _signInWithGoogle,
                  ),
                  const SizedBox(height: 20),
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const RegisterPage(),
                      ),
                    ),
                    child: const Text("Hesabın yok mu? Kaydol"),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 250,
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF0B3D5C), // Derin deniz mavisi
            Color(0xFF1A6B6B), // Okyanus yeşili
            Color(0xFF2E8B8B), // Deniz köpüğü
          ],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(80),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset('assets/logo.png', height: 100),
          const SizedBox(height: 10),
          const Text(
            "FISHERMAN FRIENDLY",
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController ctrl,
    String label,
    IconData icon,
  ) {
    return TextField(
      controller: ctrl,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.grey.shade100,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildPasswordField() {
    return TextField(
      controller: _passController,
      obscureText: !_isPasswordVisible,
      decoration: InputDecoration(
        labelText: "Şifre",
        prefixIcon: const Icon(Icons.lock),
        suffixIcon: IconButton(
          icon: Icon(
            _isPasswordVisible ? Icons.visibility : Icons.visibility_off,
          ),
          onPressed: () =>
              setState(() => _isPasswordVisible = !_isPasswordVisible),
        ),
        filled: true,
        fillColor: Colors.grey.shade100,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
