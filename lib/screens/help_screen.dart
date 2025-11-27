// DOSYA: .\lib\screens\help_screen.dart

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart'; // YENİ EKLENDİ
import 'package:turkiye_radyo/screens/about_screen.dart';
import 'package:turkiye_radyo/screens/faq_screen.dart';
import 'package:turkiye_radyo/screens/feedback_screen.dart';

class HelpScreen extends StatefulWidget { // YENİ: StatefulWidget'e dönüştü
  const HelpScreen({Key? key}) : super(key: key);
  @override
  State<HelpScreen> createState() => _HelpScreenState(); // YENİ
}

class _HelpScreenState extends State<HelpScreen> { // YENİ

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
        title: const Text('Yardım ve Destek'),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor.withOpacity(0.8),
      ),
      // **** YENİ: Column ve Expanded eklendi ****
      body: Column(
        children: [
          Expanded( // Listenin kalan alanı kaplaması için
            child: ListView(
              children: [
                ListTile(
                  leading: const Icon(Icons.quiz_outlined, color: Colors.blueAccent),

                  title: const Text('Sıkça Sorulan Sorular'),
                  subtitle: const Text('Sorularınızın yanıtlarını burada bulun'),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const FaqScreen()),

                    );
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.feedback_outlined, color: Colors.greenAccent),
                  title: const Text('Geribildirim Gönder'),
                  subtitle: const Text('Hata bildirin veya radyo istasyonu önerin'),
                      onTap: () {
                Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const FeedbackScreen()),
                );
                },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.info_outline, color: Colors.grey),
                  title: const Text('Hakkında'),
                  subtitle: const Text('Uygulama ve veri kaynakları'),
                  onTap: () {

                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const AboutScreen()),
                    );
                  },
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
    );
  }
}