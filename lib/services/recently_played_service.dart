import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/radio_station.dart';

class RecentlyPlayedService {
  static const String _recentKey = 'recently_played_radios';
  static const int _maxRecent = 10; // Son 10 radyoyu sakla

  // Singleton pattern (FavoritesService gibi)
  static final RecentlyPlayedService _instance = RecentlyPlayedService._internal();
  factory RecentlyPlayedService() {
    return _instance;
  }
  RecentlyPlayedService._internal();

  Future<void> _saveRecentList(List<RadioStation> recentStations) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String> recentJson = recentStations.map((station) {
        return json.encode(station.toJson());
      }).toList();
      await prefs.setStringList(_recentKey, recentJson);
    } catch (e) {
      print('❌ Son dinlenenler kaydedilemedi: $e');
    }
  }

  Future<List<RadioStation>> loadRecent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String>? recentJson = prefs.getStringList(_recentKey);

      if (recentJson == null || recentJson.isEmpty) {
        return [];
      }

      final List<RadioStation> recentStations = recentJson
          .map((jsonString) {
        try {
          // RadioStation.fromJson yerine _deserializeStation kullanıyoruz
          // (favorites_service.dart'taki gibi sağlam bir metod varsayarak
          // ama o private, bu yüzden fromJson kullanıyoruz)
          return RadioStation.fromJson(json.decode(jsonString));
        } catch (e) {
          print('❌ Son dinlenenler deserialize edilemedi: $e');
          return null; // Bozuk veriyi atla
        }
      })
          .where((station) => station != null && station.stationuuid.isNotEmpty)
          .cast<RadioStation>()
          .toList();

      return recentStations;
    } catch (e) {
      print('❌ Son dinlenenler yüklenemedi: $e');
      return [];
    }
  }

  Future<void> addRecent(RadioStation station) async {
    try {
      List<RadioStation> recentStations = await loadRecent();

      // Zaten listedeyse, önce onu kaldır (başa eklemek için)
      recentStations.removeWhere((s) => s.stationuuid == station.stationuuid);

      // Başına ekle
      recentStations.insert(0, station);

      // Listeyi sığdır
      if (recentStations.length > _maxRecent) {
        recentStations = recentStations.sublist(0, _maxRecent);
      }

      await _saveRecentList(recentStations);
      print('🎧 Son dinlenenlere eklendi: ${station.name}');
    } catch (e) {
      print('❌ Son dinlenenlere eklenemedi: $e');
    }
  }
}