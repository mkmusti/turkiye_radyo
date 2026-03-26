// DOSYA: .\lib\screens\radio_list_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:provider/provider.dart';
import 'package:turkiye_radyo/services/audio_player_service.dart';
import '../models/radio_station.dart';
import '../services/radio_api_service.dart';
import '../services/favorites_service.dart';
import 'player_screen.dart';

class RadioListScreen extends StatefulWidget {
  final String province;
  final String? region;
  const RadioListScreen({
    super.key,
    required this.province,
    this.region,
  });
  @override
  State<RadioListScreen> createState() => _RadioListScreenState();
}

class _RadioListScreenState extends State<RadioListScreen> {
  final RadioApiService _apiService = RadioApiService();
  final FavoritesService _favoritesService = FavoritesService();

  List<RadioStation> _stations = [];
  List<RadioStation> _filteredStations = [];
  bool _isLoading = true;
  String _searchQuery = '';
  Set<String> _favoriteIds = {};

  // Reklam için değişkenler
  BannerAd? _bannerAd;
  bool _isBannerLoaded = false;
  final String _adUnitId = 'ca-app-pub-6890807918605748/2381305695';
  @override
  void initState() {
    super.initState();
    _loadRadios();
    _loadFavorites();
    _loadBannerAd();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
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

  Future<void> _loadRadios() async {
    setState(() => _isLoading = true);
    try {
      print('🎵 Radyolar yükleniyor...');
      print('📍 İl: ${widget.province}');
      print('🗺️ Bölge: ${widget.region}');

      List<RadioStation> stations;
      if (widget.region == 'Tüm Türkiye' ||
          (widget.province.isEmpty && widget.region == null)) {
        print('🇹🇷 Tüm Türkiye radyoları getiriliyor');
        // ÖNEMLİ: Bir önceki adımda eklediğimiz manuel listeyi de içeren metodu kullan
        stations = await _apiService.getCompleteTurkishRadios();
      } else if (widget.region != null && widget.province.isEmpty) {
        print('🌍 Bölge radyoları getiriliyor: ${widget.region}');
        stations = await _apiService.getRadiosByRegion(widget.region!);
      } else {
        print('🏙️ İl radyoları getiriliyor: ${widget.province}');
        stations = await _apiService.getRadiosByProvince(widget.province);
      }

      print('✅ ${stations.length} radyo yüklendi');
      setState(() {
        _stations = stations;
        _filteredStations = stations;
        _isLoading = false;
      });
      if (stations.isEmpty) {
        print('⚠️ Liste boş geldi');
      }
    } catch (e) {
      print('❌ HATA: $e');
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Radyolar yüklenemedi: $e'),
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Tekrar Dene',
              onPressed: _loadRadios,

            ),
          ),
        );
      }
    }
  }

  Future<void> _loadFavorites() async {
    final favorites = await _favoritesService.loadFavorites();
    setState(() {
      _favoriteIds = favorites.map((s) => s.stationuuid).toSet();
    });
  }

  void _filterStations(String query) {
    setState(() {
      _searchQuery = query;
      if (query.isEmpty) {
        _filteredStations = _stations;
      } else {
        _filteredStations = _stations
            .where((s) =>
        s.name.toLowerCase().contains(query.toLowerCase()) ||
            (s.state.toLowerCase().contains(query.toLowerCase()) ?? false))

            .toList();
      }
    });
  }

  Future<void> _toggleFavorite(RadioStation station) async {
    final isFav = _favoriteIds.contains(station.stationuuid);
    if (isFav) {
      await _favoritesService.removeFavorite(station.stationuuid);
      setState(() => _favoriteIds.remove(station.stationuuid));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Favorilerden çıkarıldı')),
        );
      }
    } else {
      await _favoritesService.addFavorite(station);
      setState(() => _favoriteIds.add(station.stationuuid));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Favorilere eklendi')),
        );
      }
    }
  }

  void _playStation(RadioStation station, int index) {
    print('🎵 Radyo oynatılıyor: ${station.name} - Index: $index');
// 1. Audio Handler'ı al (Provider'dan)
    final audioHandler = Provider.of<RadioAudioHandler>(context, listen: false);
// 2. Tüm listeyi MediaItem'a çevir
    final queue = _filteredStations.map((s) => s.toMediaItem()).toList();
// 3. DEBUG: Listeyi kontrol et
    print('📋 Queue uzunluğu: ${queue.length}');
    print('🎯 Seçilen index: $index');
    print('🎵 Seçilen radyo: ${station.name}');

    // 4. Geçerli index kontrolü
    if (index < 0 || index >= queue.length) {
      print('❌ HATA: Geçersiz index: $index');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Radyo seçilemedi: Geçersiz konum'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // 5. Oynatıcıyı başlat
    audioHandler.playQueue(queue, index);
// 6. PlayerScreen'i aç
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const PlayerScreen(),
      ),
    );
  }

  String _getAppBarTitle() {
    if (widget.province.isEmpty && widget.region == null) {
      return 'Tüm Radyolar';
    } else if (widget.province.isNotEmpty) {
      return '${widget.province} Radyoları';
    } else {
      return '${widget.region} Radyoları';
    }
  }

  @override
  Widget build(BuildContext context) {

    // **** TEMA RENKLERİNİ AL ****
    final Color glassColor = Colors.white.withOpacity(0.1);
    final Color glassBorderColor = Colors.white.withOpacity(0.2);
    final Color accentColor = Theme.of(context).colorScheme.secondary;
    const Color iconColor = Colors.white70;

    return Scaffold(
      appBar: AppBar(
        title: Text(_getAppBarTitle()),
        // Camsı tema için arka planı kaldır (main.dart'tan alacak)
        backgroundColor: Colors.transparent,
        actions: [
          if (_stations.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 16, top: 16),

              child: Text(
                '${_filteredStations.length} radyo',
                style: const TextStyle(fontSize: 16),
              ),
            ),
        ],
      ),
      body: Column(
        children: [

          // **** ARAMA ALANI GÜNCELLENDİ (TEMA) ****
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              style: const TextStyle(color: Colors.white), // Yazı rengi
              decoration: InputDecoration(
                hintText: 'Radyo ara...',
                hintStyle: const TextStyle(color: iconColor), // Hint rengi
                prefixIcon: const Icon(Icons.search, color: iconColor), // İkon rengi

                filled: true,
                fillColor: glassColor, // Camsı dolgu rengi

                // Kenarlık (Normal Durum)
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: glassBorderColor), // Camsı kenarlık
                ),
                // Kenarlık (Odaklanma Durumu)
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: accentColor, width: 2), // Vurgu rengi
                ),
                // Kenarlık (Genel)
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: _filterStations,
            ),
          ),

          Expanded(
            child: _isLoading
                ?
            const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),

                  Text('Radyolar yükleniyor...'),
                ],
              ),
            )
                : _filteredStations.isEmpty
                ?
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.radio, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),

                  Text(
                    _searchQuery.isEmpty
                        ? 'Radyo bulunamadı'
                        : '"$_searchQuery" için sonuç bulunamadı',

                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                  ),

                  if (_searchQuery.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: ElevatedButton(

                        onPressed: _loadRadios,
                        child: const Text('Tekrar Dene'),
                      ),
                    ),
                ],

              ),
            )
                : RefreshIndicator(
              onRefresh: _loadRadios,
              child: ListView.builder(
                itemCount: _filteredStations.length,
                itemBuilder: (context, index) {

                  final station = _filteredStations[index];
                  final isFavorite = _favoriteIds.contains(station.stationuuid);

                  // DEBUG: Her öğe için bilgi
                  if (kDebugMode) {
                    print('📱 Liste öğesi $index: ${station.name}');
                  }

                  // Card, ana temadaki (main.dart) camsı stili alacak
                  return Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,

                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        // Renk temadan alındı
                        backgroundColor: Theme.of(context).primaryColor.withOpacity(0.5),

                        child: station.favicon.isNotEmpty
                            ? ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.network(

                            station.favicon,
                            errorBuilder: (_, __, ___) => Icon(Icons.radio, color: Theme.of(context).colorScheme.secondary),
                            loadingBuilder: (_, child, loadingProgress) {

                              if (loadingProgress == null) return child;
                              return Icon(Icons.radio, color: Theme.of(context).colorScheme.secondary);
                            },

                          ),
                        )
                            : Icon(Icons.radio, color: Theme.of(context).colorScheme.secondary),
                      ),

                      title: Text(
                        station.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                        maxLines: 1,

                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children:
                        [
                          if (station.state.isNotEmpty)
                            Text('📍 ${station.state}'),
                          if (station.bitrate > 0)

                            Text(
                              '${station.codec} • ${station.bitrate}kbps',
                              style: TextStyle(

                                fontSize: 12,
                                color: Colors.grey.shade400, // Alt metin rengi
                              ),

                            ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,

                        children: [
                          IconButton(
                            icon: Icon(

                              isFavorite ? Icons.favorite : Icons.favorite_border,
                              color: isFavorite ?
                              Colors.red : Colors.grey,
                            ),
                            onPressed: () => _toggleFavorite(station),
                          ),

                          IconButton(
                            // Renk temadan alındı
                            icon: Icon(Icons.play_circle_filled, color: Theme.of(context).colorScheme.secondary, size: 32),
                            onPressed: () => _playStation(station, index),

                          ),
                        ],
                      ),
                      onTap: () => _playStation(station, index),
                    ),

                  );
                },
              ),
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
      floatingActionButton: _stations.isNotEmpty
          ?
      FloatingActionButton(
        heroTag: null,
        onPressed: () {
          // Yukarı kaydırma işlevi eklenebilir
        },
        child: const Icon(Icons.arrow_upward),
      )
          : null,
    );
  }
}