// DOSYA: .\lib\screens\about_screen.dart

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart'; // YENİ EKLENDİ

class AboutScreen extends StatefulWidget { // YENİ: StatefulWidget'e dönüştü
  const AboutScreen({Key? key}) : super(key: key);
  @override
  State<AboutScreen> createState() => _AboutScreenState(); // YENİ
}

class _AboutScreenState extends State<AboutScreen> { // YENİ

  // **** YENİ: REKLAM KODLARI ****
  BannerAd? _bannerAd;
  bool _isBannerLoaded = false;
  final String _adUnitId = 'ca-app-pub-6890807918605748/2381305695';
  @override
  void initState() {
    super.initState();
    _loadBannerAd();
  }

  void _loadBannerAd() {
    _bannerAd = BannerAd(
      adUnitId: _adUnitId,
      request: const AdRequest(),
      size: AdSize.banner,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          setState(() {
            _isBannerLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, err) {
          print('BannerAd yüklenemedi: $err');
          ad.dispose();
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          title: const Text('Hakkında'),
          backgroundColor: Theme.of(context).scaffoldBackgroundColor.withOpacity(0.8),
        ),
        body: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              // Üstteki içeriği ortalamak için Expanded

              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // İkon

                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,

                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Icon(
                          Icons.radio,

                          size: 60,
                          color: Theme.of(context).primaryColor, // Temadan al
                        ),
                      ),
                      const SizedBox(height:
                      24),
                      const Text(
                        'Türkiye Radyoları',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                      ),

                      const SizedBox(height: 8),
                      Text(
                        'Versiyon 1.0.0+1', // pubspec.yaml'dan
                        style: TextStyle(fontSize: 16, color: Colors.grey.shade400),

                      ),
                      const SizedBox(height: 32),
                      Card(
                        color: Theme.of(context).cardTheme.color,
                        child: Padding(

                          padding: const EdgeInsets.all(16.0),
                          child: Text(
                            'Bu uygulama, dünya çapında açık kaynaklı ve topluluk tarafından yönetilen bir radyo istasyonu veritabanı olan "radio-browser.info" API\'sini kullanmaktadır.',

                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey.shade300),
                          ),
                        ),

                      ),
                    ],
                  ),
                ),
              ),

              // Alttaki telif hakkı bilgisi

              Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: Column(
                  children: [
                  Text(
                  'Mustafa KARAOSMAN',

                  style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                ),
                const SizedBox(height: 4),
                Text(
                  'mkmusti@gmail.com',

                  style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                ),
                const SizedBox(height: 8),
                Text('(c) 2025',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),

        // **** YENİ: REKLAM ALANI ****
        if (_isBannerLoaded)
    SizedBox(
      width: _bannerAd!.size.width.toDouble(),
      height: _bannerAd!.size.height.toDouble(),
      child: AdWidget(ad: _bannerAd!),
    )
    else
    const SizedBox(height: 50),
    ],

    ),
    ),
    );
  }
}