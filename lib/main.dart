// DOSYA: .\lib\main.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:turkiye_radyo/services/audio_player_service.dart';
import 'screens/map_screen.dart';
import 'package:audio_service/audio_service.dart';
import 'package:provider/provider.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'dart:developer' as developer;

// Handler'ı nullable yapıyoruz
RadioAudioHandler? _audioHandler;

Future<void> main() async {
  developer.log('Uygulama başlıyor... main() metodu çalıştı.', name: 'main');
  WidgetsFlutterBinding.ensureInitialized();
  developer.log('WidgetsFlutterBinding.ensureInitialized() tamamlandı.', name: 'main');

  // Reklamları Başlatma
  try {
    await MobileAds.instance.initialize();
    developer.log('MobileAds.instance.initialize() BAŞARILI.', name: 'main');
  } catch (e) {
    developer.log('MobileAds.instance.initialize() HATA VERDİ: $e', name: 'main.error');
  }

  // Audio Servisi Başlatma - Düzeltilmiş versiyon
  bool audioServiceInitialized = false;
  try {
    developer.log('AudioService.init() ÇAĞRILIYOR...', name: 'main');

    _audioHandler = await AudioService.init(
      builder: () => RadioAudioHandler(),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.turkiye.radyo.channel.audio',
        androidNotificationChannelName: 'Türkiye Radyoları',
        androidStopForegroundOnPause: true,
        androidShowNotificationBadge: true,
        androidNotificationIcon: 'mipmap/ic_launcher',
        preloadArtwork: true,
      ),
    );
    developer.log('AudioService.init() BAŞARILI.', name: 'main');
    audioServiceInitialized = true;
  } catch (e, stackTrace) {
    developer.log('AudioService.init() HATA VERDİ: $e', name: 'main.error');
    developer.log('Stack Trace: $stackTrace', name: 'main.error');

    // Fallback: Basit bir handler oluştur
    try {
      _audioHandler = RadioAudioHandler();
      audioServiceInitialized = true;
      developer.log('Fallback handler oluşturuldu.', name: 'main');
    } catch (fallbackError) {
      developer.log('Fallback handler da başarısız: $fallbackError', name: 'main.error');
    }
  }

  // Ekran Yönlendirme
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  developer.log('Ekran yönlendirmesi ayarlandı.', name: 'main');

  // Uygulamayı başlat
  if (audioServiceInitialized && _audioHandler != null) {
    runApp(
      Provider<RadioAudioHandler>.value(
        value: _audioHandler!,
        child: const TurkiyeRadyoApp(),
      ),
    );
    developer.log('runApp() BAŞARILI (Provider ile).', name: 'main');
  } else {
    // Fallback: Handler olmadan çalıştır
    developer.log('runApp() FALLBACK (Handler OLMADAN).', name: 'main');
    runApp(const TurkiyeRadyoApp());
  }
}

class TurkiyeRadyoApp extends StatelessWidget {
  const TurkiyeRadyoApp({Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) {

    // **** TEMA GÜNCELLEMESİ (MOR-LACİVERT & GLASS) ****

    const Color primaryColor = Colors.deepPurple;
    const Color accentColor = Colors.indigoAccent;
    // Koyu mor-lacivert arka plan
    const Color scaffoldColor = Color(0xFF1A1A2E);
    // Camsı panel rengi
    final Color glassColor = Colors.white.withOpacity(0.1);
    final Color glassBorderColor = Colors.white.withOpacity(0.2);

    return MaterialApp(
      title: 'Türkiye Radyoları',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        primaryColor: primaryColor,
        scaffoldBackgroundColor: scaffoldColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          brightness: Brightness.dark,
          secondary: accentColor,
        ),
        cardTheme: CardThemeData(
          color: glassColor,
          elevation: 0, // Camsı tema için gölge kaldırıldı
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            // Camsı kenar
            side: BorderSide(color: glassBorderColor, width: 1),
          ),
        ),
        appBarTheme: AppBarTheme(
          centerTitle: true,
          elevation: 0,
          // Camsı AppBar arka planı
          backgroundColor: glassColor.withOpacity(0.5),
        ),

        // **** DÜZELTME: BottomAppBarTheme -> BottomAppBarThemeData ****
        bottomAppBarTheme: BottomAppBarThemeData(
          color: glassColor.withOpacity(0.5),
          elevation: 0,
        ),

        // Modal pencereler için
        bottomSheetTheme: BottomSheetThemeData(
          backgroundColor: scaffoldColor.withOpacity(0.9),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
        ),
        // Buton renklerini temaya uygun hale getir
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: accentColor),
        ),
        iconTheme: const IconThemeData(color: Colors.white70),
      ),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );
    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );
    _controller.forward();

    // 2.5 saniye sonra ana ekrana geç
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const MapScreen()),
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          // Splash ekranı da yeni temaya uygun
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.deepPurple.shade700,
              Colors.indigo.shade500,
              Colors.deepPurple.shade300,
            ],
          ),
        ),
        child: Center(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo/İkon
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.radio,
                      size: 80,
                      color: Colors.deepPurple, // Renk güncellendi
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Uygulama adı
                  const Text(
                    '🇹🇷 TÜRKİYE RADYOLARI',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'Canlı Radyo Yayınları',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                      letterSpacing: 1,
                    ),
                  ),

                  const SizedBox(height: 60),

                  // Loading indicator
                  const SizedBox(
                    width: 40,
                    height: 40,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}