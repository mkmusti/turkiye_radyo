// DOSYA: .\lib\screens\feedback_screen.dart

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart'; // YENİ EKLENDİ
import 'package:url_launcher/url_launcher.dart';

class FeedbackScreen extends StatefulWidget { // YENİ: StatefulWidget'e dönüştü
  const FeedbackScreen({Key? key}) : super(key: key);

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState(); // YENİ
}

class _FeedbackScreenState extends State<FeedbackScreen> { // YENİ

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

// E-posta gönderme fonksiyonu
  Future<void> _launchEmail(BuildContext context, String subject) async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: 'destek@turkiyeradyo.com',
      query: 'subject=${Uri.encodeComponent(subject)}',
    );
    try {
      if (await canLaunchUrl(emailUri)) {
        await launchUrl(emailUri);
      } else {
        throw 'E-posta uygulaması açılamadı.';
      }
    } catch (e) {
      if (!mounted) return; // YENİ: Context kontrolü
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Hata: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Geribildirim Gönder'),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor.withOpacity(0.8),
      ),
      // **** YENİ: Column ve Expanded eklendi ****
      body: Column(
        children: [
          Expanded(
            child: ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child:
                  Text(
                    'Görüşleriniz bizim için önemlidir. Lütfen aşağıdaki seçeneklerden birini kullanarak bize ulaşın.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.bug_report, color: Colors.redAccent),
                  title:
                  const Text('Hata Bildir'),
                  subtitle: const Text('Uygulamada bir sorunla karşılaştım'),
                  onTap: () => _launchEmail(context, 'Hata Bildirimi: Türkiye Radyoları'),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.add_box_outlined, color: Colors.greenAccent),
                  title: const Text('Radyo İstasyonu Öner'),
                  subtitle: const Text('Listede eksik bir radyo mu var?'),
                  onTap: () => _launchEmail(context, 'Radyo Önerisi: Türkiye Radyoları'),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.comment_outlined, color: Colors.blueAccent),
                  title: const
                  Text('Genel Görüş'),
                  subtitle: const Text('İstek veya önerilerinizi paylaşın'),
                  onTap: () => _launchEmail(context, 'Görüş/Öneri: Türkiye Radyoları'),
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