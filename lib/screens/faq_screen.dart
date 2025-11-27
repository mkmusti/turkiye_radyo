// DOSYA: .\lib\screens\faq_screen.dart

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class FaqScreen extends StatefulWidget {
  const FaqScreen({Key? key}) : super(key: key);
  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {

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
          title: const Text('Sıkça Sorulan Sorular'),
          backgroundColor: Theme.of(context).scaffoldBackgroundColor.withOpacity(0.8),
        ),
        body: Column(
            children: [
        Expanded(
        child: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
    // **** YENİ: MİNİ OYNATICI SORUSU ****
    const ExpansionTile(
    leading: Icon(Icons.play_circle_outline),
    title: Text('Harita ekranının altındaki oynatıcı nedir?'),
    children: [
    Padding(
    padding: EdgeInsets.all(16.0),
    child: Text(
    'Bu mini oynatıcı, en son dinlediğiniz radyoyu gösterir.\n\nUygulamayı kapatsanız bile bu radyoyu hafızasında tutar. Oynat tuşuna basarak kaldığınız yerden devam edebilir veya oynatıcıya tıklayarak tam ekran radyo çalar ekranına gidebilirsiniz.'
    ),
    ),
    ],
    ),
    const Divider(),

    // **** YENİ: GÖRSELLEŞTİRİCİ SORUSU ****
    const ExpansionTile(
    leading: Icon(Icons.bar_chart_outlined),
    title: Text('Radyo çalarken çıkan grafik/çubuk ikonları nedir?'),
    children: [
    Padding(
    padding: EdgeInsets.all(16.0),
    child: Text(
    'Bunlar ses görselleştiricileridir. Radyo çalar ekranındayken üstteki (çubuk grafik) ikonuna tıklayarak Spektrum, VU Metre veya kapalı modu arasında geçiş yapabilirsiniz.\n\nNot: Bu görseller şu anda demo animasyonlardır, radyonun ses verisini gerçek zamanlı analiz etmezler.'
    ),
    ),
    ],
    ),
    const Divider(),

    // **** GÜNCELLENDİ: ARKA PLAN SORUSU (Pil uyarısı hakkında) ****
    const ExpansionTile(
    leading: Icon(Icons.stop_circle_outlined),
    title: Text('Uygulama arka plandayken müzik neden duruyor?'),
    children: [
    Padding(
    padding: EdgeInsets.all(16.0),
    child: Text(
    'Uygulamamız, arka planda kesintisiz çalmak için "Audio Service" altyapısını kullanır. Android ve iOS cihazlar, pil tasarrufu için uygulamaları otomatik olarak kapatabilir.\n\nEğer bu sorunu yaşıyorsanız (veya ilk açılışta çıkan uyarıyı kapattıysanız), lütfen telefonunuzun Ayarlar > Uygulamalar > Türkiye Radyoları > Pil bölümünden, uygulama için "Arka plan etkinliğine izin ver" veya "Pil optimizasyonunu kapat" (Kısıtlama Yok) seçeneğini aktif hale getirin.'
    ),
    ),
    ],
    ),
    const Divider(),

    // **** GÜNCELLENDİ: RADYO ÇALMIYOR SORUSU ****
    const ExpansionTile(
    leading: Icon(Icons.music_off_outlined),
    title: Text('Radyo çalmaya başlamıyor veya hata veriyor.'),
    children: [
    Padding(
    padding: EdgeInsets.all(16.0),
    child: Text(
    'Bunun birkaç sebebi olabilir:\n\n1. Radyo istasyonu geçici olarak çevrimdışı olabilir. (Bu durumda "Radyo Çalınamıyor" uyarısı alırsınız.)\n\n2. İnternet bağlantınız yavaş veya kopmuş olabilir.\n\n3. Bazı radyo yayınları (AAC+ vb.) Windows veya Web platformlarında desteklenmiyor olabilir.\n\nLütfen önce farklı bir radyo istasyonunu, ardından internet bağlantınızı kontrol edin.'
    ),
    ),
    ],
    ),
    const Divider(),

    const ExpansionTile(
    leading: Icon(Icons.search_off),
    title: Text('Aradığım ilde neden radyo bulamıyorum?'),
    children: [
    Padding(
    padding: EdgeInsets.all(16.0),
    child: Text(
    'Kullandığımız radyo veritabanındaki (radio-browser.info) istasyonların "il" bilgisi bazen eksik veya hatalı olabilmektedir.\n\nBu sorunu çözmek için, sadece il bilgisine değil, radyonun adına da bakıyoruz. Örneğin, "Konya" seçtiğinizde, adı "Radyo Konya" olan istasyonlar da (il bilgisi boş olsa bile) listenize düşecektir.'
    ),
    ),
    ],
    ),
    ],
    ),
    ),

    // REKLAM ALANI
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