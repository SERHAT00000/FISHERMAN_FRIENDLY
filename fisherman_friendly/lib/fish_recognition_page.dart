import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'database_helper.dart';
import 'fish_list_page.dart';
import 'login_page.dart';
import 'ml_service.dart';
import 'native_library.dart';

class FishRecognitionPage extends StatefulWidget {
  const FishRecognitionPage({super.key});
  @override
  State<FishRecognitionPage> createState() => _FishRecognitionPageState();
}

class _FishRecognitionPageState extends State<FishRecognitionPage> {
  File? _selectedImage;
  Map<String, dynamic>? _predictionResult;
  bool _isProcessing = false;
  String _processingStatus = '';
  final MLService _mlService = MLService();

  @override
  void initState() {
    super.initState();
    _mlService.initializeModel();
    NativeLibrary.instance.initialize();
  }

  @override
  void dispose() {
    _mlService.dispose();
    super.dispose();
  }

  String _resolveFishName(String? raw) {
    if (raw == null) return 'Bilinmeyen Tür';
    if (raw.toUpperCase() == 'NOT_FISH' || raw == 'Tanınamadı') {
      return 'Görsel Tanımlanamıyor';
    }
    return raw;
  }

  Future<void> _runPrediction(File imageFile) async {
    final result = await _mlService.predict(imageFile);
    if (!mounted) return;

    if (result['isNotFish'] == true ||
        result['fishName']?.toString().toUpperCase() == 'NOT_FISH' ||
        result['fishName'] == 'Tanınamadı') {
      setState(() {
        _predictionResult = null;
        _selectedImage = null;
        _isProcessing = false;
      });
      _showNotFishWarning();
      return;
    }

    if (result['fishName'] != 'Hata') {
      await DatabaseHelper().addFishToHistory(
        name: _resolveFishName(result['fishName']),
        info: 'Yapay Zeka Teşhisi',
        confidence: result['rawConfidence'] ?? 0.0,
      );
      if (!mounted) return;
      _showSuccessSnackBar();
    }

    setState(() {
      _predictionResult = {
        ...result,
        'fishName': _resolveFishName(result['fishName']),
      };
      _isProcessing = false;
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? pickedFile = await ImagePicker().pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1024,
      maxHeight: 1024,
    );
    if (pickedFile == null) return;

    final File imageFile = File(pickedFile.path);
    setState(() {
      _isProcessing = true;
      _processingStatus = 'Görsel hazırlanıyor...';
      _predictionResult = null;
      _selectedImage = imageFile;
    });

    try {
      final preparedImage = await NativeLibrary.instance.prepareImage(
        imageFile,
      );
      if (!mounted) return;

      setState(() {
        _selectedImage = preparedImage;
        _processingStatus = 'Balık türü teşhis ediliyor...';
      });

      await _runPrediction(preparedImage);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _predictionResult = {
          'fishName': 'Görsel Tanımlanamıyor',
          'confidenceScore': '0',
        };
      });
      _showErrorSnackBar('İşlem başarısız: $error');
    }
  }

  void _showNotFishWarning() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(
          Icons.warning_amber_rounded,
          color: Colors.orange,
          size: 50,
        ),
        title: const Text(
          'Görsel Tanımlanamıyor',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Lütfen balığı daha net ve yakından çekin. Arka planın sade olması teşhisi kolaylaştırır.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Tamam',
              style: TextStyle(fontSize: 16, color: Color(0xFF1A6B6B)),
            ),
          ),
        ],
      ),
    );
  }

  void _showSuccessSnackBar() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Balık başarıyla günlüğe kaydedildi!'),
        backgroundColor: Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'FISHERMAN FRIENDLY',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2),
        ),
        backgroundColor: const Color(0xFF1A3C5A),
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      drawer: _buildDrawer(context, user),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 30),
            _buildImageDisplay(),
            const SizedBox(height: 30),
            _buildResultArea(),
            const SizedBox(height: 40),
            _buildActionButtons(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildImageDisplay() {
    return Center(
      child: Container(
        height: 280,
        width: 280,
        decoration: BoxDecoration(
          color: const Color(0xFFE8F4F4),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: const Color(0xFF1A6B6B).withValues(alpha: 0.3),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1A3C5A).withValues(alpha: 0.15),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: _selectedImage == null
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Opacity(
                    opacity: 0.4,
                    child: Image.asset('assets/logo.png', height: 100),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Balığını Tanı',
                    style: TextStyle(
                      color: const Color(0xFF1A6B6B).withValues(alpha: 0.6),
                      fontSize: 14,
                    ),
                  ),
                ],
              )
            : ClipRRect(
                borderRadius: BorderRadius.circular(23),
                child: Image.file(_selectedImage!, fit: BoxFit.contain),
              ),
      ),
    );
  }

  Widget _buildResultArea() {
    if (_isProcessing) {
      return Column(
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 12),
          Text(
            _processingStatus,
            style: TextStyle(
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );
    }

    if (_predictionResult != null) {
      return Column(
        children: [
          Text(
            _predictionResult!['fishName'] ?? 'Bilinmeyen Tür',
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0B3D5C),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Güven Oranı: %${_predictionResult!['confidenceScore'] ?? '0'}',
            style: const TextStyle(
              fontSize: 18,
              color: Color(0xFF2E8B57),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }

    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 24),
      child: Text(
        'Lütfen bir fotoğraf seçin veya çekin\n\nNOT: Fotoğrafı çekmeden önce balığın net bir şekilde göründüğünden emin olun. Arka planın sade olması teşhisi kolaylaştırır.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.grey, fontSize: 13, height: 1.5),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildBtn(
          Icons.camera_alt,
          'Kamera',
          () => _pickImage(ImageSource.camera),
        ),
        const SizedBox(width: 20),
        _buildBtn(
          Icons.photo_library,
          'Galeri',
          () => _pickImage(ImageSource.gallery),
        ),
      ],
    );
  }

  Widget _buildBtn(IconData icon, String label, VoidCallback onTap) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF1A6B6B),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context, User? user) {
    return Drawer(
      backgroundColor: const Color(0xFFF5F0E8),
      child: ListView(
        children: [
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF0B3D5C), Color(0xFF1A6B6B)],
              ),
            ),
            accountName: const Text('Profilim'),
            accountEmail: Text(user?.email ?? ''),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Image.asset('assets/logo.png'),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.history, color: Color(0xFF1A6B6B)),
            title: const Text('Av Günlüğüm'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    const FishListPage(title: 'Av Günlüğüm', filter: 1),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.menu_book, color: Color(0xFF1A6B6B)),
            title: const Text('Balık Ansiklopedisi'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    const FishListPage(title: 'Ansiklopedi', filter: 0),
              ),
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Çıkış Yap'),
            onTap: () async {
              await FirebaseAuth.instance.signOut();
              if (!context.mounted) return;
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const LoginPage()),
              );
            },
          ),
        ],
      ),
    );
  }
}
