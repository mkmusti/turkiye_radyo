import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/radio_station.dart';

class FavoritesService {
  static const String _favoritesKey = 'favorite_radios';
  static final FavoritesService _instance = FavoritesService._internal();

  factory FavoritesService() {
    return _instance;
  }

  FavoritesService._internal();

  // Favorileri kaydet
  Future<void> _saveFavorites(List<RadioStation> favorites) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String> favoritesJson = favorites.map((station) {
        return json.encode(station.toJson());
      }).toList();

      await prefs.setStringList(_favoritesKey, favoritesJson);
      print('✅ Favoriler kaydedildi: ${favorites.length} radyo');
    } catch (e) {
      print('❌ Favoriler kaydedilemedi: $e');
      throw Exception('Favoriler kaydedilemedi: $e');
    }
  }

  // Favorileri yükle
  Future<List<RadioStation>> loadFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String>? favoritesJson = prefs.getStringList(_favoritesKey);

      if (favoritesJson == null || favoritesJson.isEmpty) {
        print('📝 Favori bulunamadı, boş liste döndürülüyor');
        return [];
      }

      final List<RadioStation> favorites = favoritesJson
          .map((jsonString) {
            return _deserializeStation(jsonString);
          })
          .where((station) => station.stationuuid.isNotEmpty)
          .toList();

      print('✅ Favoriler yüklendi: ${favorites.length} radyo');
      return favorites;
    } catch (e) {
      print('❌ Favoriler yüklenemedi: $e');
      return [];
    }
  }

  // Favori ekle
  Future<void> addFavorite(RadioStation station) async {
    try {
      final List<RadioStation> favorites = await loadFavorites();

      // Zaten favoride var mı kontrol et
      final bool alreadyExists = favorites.any((s) => s.stationuuid == station.stationuuid);

      if (alreadyExists) {
        print('ℹ️ Radyo zaten favorilerde: ${station.name}');
        return;
      }

      favorites.add(station);
      await _saveFavorites(favorites);
      print('⭐ Favori eklendi: ${station.name}');
    } catch (e) {
      print('❌ Favori eklenemedi: $e');
      throw Exception('Favori eklenemedi: $e');
    }
  }

  // Favoriden çıkar
  Future<void> removeFavorite(String stationUuid) async {
    try {
      final List<RadioStation> favorites = await loadFavorites();
      final int initialLength = favorites.length;

      favorites.removeWhere((station) => station.stationuuid == stationUuid);

      if (favorites.length < initialLength) {
        await _saveFavorites(favorites);
        print('🗑️ Favori çıkarıldı: $stationUuid');
      } else {
        print('ℹ️ Favori bulunamadı: $stationUuid');
      }
    } catch (e) {
      print('❌ Favori çıkarılamadı: $e');
      throw Exception('Favori çıkarılamadı: $e');
    }
  }

  // Favori mi kontrol et
  Future<bool> isFavorite(String stationUuid) async {
    try {
      final List<RadioStation> favorites = await loadFavorites();
      final bool isFav = favorites.any((station) => station.stationuuid == stationUuid);
      print('${isFav ? '❤️' : '🤍'} Favori kontrolü: $stationUuid -> $isFav');
      return isFav;
    } catch (e) {
      print('❌ Favori kontrolü başarısız: $e');
      return false;
    }
  }

  // Favori sayısını getir
  Future<int> getFavoriteCount() async {
    final favorites = await loadFavorites();
    return favorites.length;
  }

  // Tüm favorileri temizle
  Future<void> clearAllFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_favoritesKey);
      print('🗑️ Tüm favoriler temizlendi');
    } catch (e) {
      print('❌ Favoriler temizlenemedi: $e');
      throw Exception('Favoriler temizlenemedi: $e');
    }
  }

  // Favorileri ID listesi olarak getir
  Future<Set<String>> getFavoriteIds() async {
    final favorites = await loadFavorites();
    return favorites.map((station) => station.stationuuid).toSet();
  }

  // JSON string'den RadioStation'a çevir
  RadioStation _deserializeStation(String jsonString) {
    try {
      final Map<String, dynamic> stationMap = json.decode(jsonString);

      return RadioStation(
        stationuuid: stationMap['stationuuid']?.toString() ?? '',
        name: stationMap['name']?.toString() ?? 'Bilinmeyen Radyo',
        url: stationMap['url']?.toString() ?? '',
        urlResolved: stationMap['url_resolved']?.toString() ?? stationMap['url']?.toString() ?? '',
        homepage: stationMap['homepage']?.toString() ?? '',
        favicon: stationMap['favicon']?.toString() ?? '',
        tags: stationMap['tags']?.toString() ?? '',
        country: stationMap['country']?.toString() ?? '',
        countrycode: stationMap['countrycode']?.toString() ?? '',
        state: stationMap['state']?.toString() ?? '',
        language: stationMap['language']?.toString() ?? '',
        votes: _parseInt(stationMap['votes']),
        negativevotes: _parseInt(stationMap['negativevotes']),
        clickcount: _parseInt(stationMap['clickcount']),
        clicktrend: _parseInt(stationMap['clicktrend']),
        codec: stationMap['codec']?.toString() ?? 'MP3',
        bitrate: _parseInt(stationMap['bitrate']),
        changeuuid: stationMap['changeuuid']?.toString() ?? stationMap['stationuuid']?.toString() ?? '',
        hls: _parseBool(stationMap['hls']),
        lastCheckOk: _parseBool(stationMap['lastcheckok']),
        lastCheckTime: _parseInt(stationMap['lastchecktime']),
        lastCheckOkTime: _parseInt(stationMap['lastcheckoktime']),
        lastLocalCheckTime: _parseInt(stationMap['lastlocalchecktime']),
        languageCodes: stationMap['languagecodes']?.toString() ?? '',
      );
    } catch (e) {
      print('❌ Radyo deserialize edilemedi: $e - JSON: $jsonString');
      // Geçersiz veri için boş bir radyo döndür
      return RadioStation(
        stationuuid: '',
        name: 'Geçersiz Radyo',
        url: '',
        urlResolved: '',
        homepage: '',
        favicon: '',
        tags: '',
        country: '',
        countrycode: '',
        state: '',
        language: '',
        votes: 0,
        negativevotes: 0,
        clickcount: 0,
        clicktrend: 0,
        codec: 'MP3',
        bitrate: 0,
        changeuuid: '',
        hls: false,
        lastCheckOk: false,
        lastCheckTime: 0,
        lastCheckOkTime: 0,
        lastLocalCheckTime: 0,
        languageCodes: '',
      );
    }
  }

  int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    if (value is double) return value.toInt();
    return 0;
  }

  bool _parseBool(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    if (value is int) return value == 1;
    if (value is String) {
      return value.toLowerCase() == 'true' || value == '1';
    }
    return false;
  }

  // Debug: Favorileri konsola yazdır
  Future<void> debugPrintFavorites() async {
    final favorites = await loadFavorites();
    print('🐛 DEBUG - Favoriler:');
    for (int i = 0; i < favorites.length; i++) {
      final station = favorites[i];
      print('  $i: ${station.name} (${station.stationuuid}) - ${station.state}');
    }
    print('🐛 Toplam: ${favorites.length} favori');
  }

  // Favori durumunu toggle et
  Future<void> toggleFavorite(RadioStation station) async {
    final isFav = await isFavorite(station.stationuuid);
    if (isFav) {
      await removeFavorite(station.stationuuid);
    } else {
      await addFavorite(station);
    }
  }
}
