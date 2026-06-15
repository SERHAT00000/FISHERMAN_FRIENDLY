import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'login_page.dart';
import 'fish_recognition_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const FishermanFriendlyApp());
}

class FishermanFriendlyApp extends StatelessWidget {
  const FishermanFriendlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Fisherman Friendly',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0D4F4F),
          primary: const Color(0xFF1A6B6B),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F0E8),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1A3C5A),
          foregroundColor: Colors.white,
        ),
      ),
      // AuthStateChanges dinleyicisi hala aynı mantıkla çalışıyor
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          // snapshot.hasData: Kullanıcı giriş yapmış mı?
          if (snapshot.hasData) {
            // Giriş yapmışsa doğrudan balık tanıma sayfasına git
            return const FishRecognitionPage();
          } else {
            // Giriş yapmamışsa Giriş Sayfasına (LoginPage) yönlendir
            return const LoginPage();
          }
        },
      ),
    );
  }
}
