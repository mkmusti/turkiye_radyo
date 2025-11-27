// DOSYA: .\lib\services\radio_api_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/radio_station.dart';
// Bu sınıf (RegionService) dosyanın içinde kalmalı
class RegionService {
  static final Map<String, List<String>> regionToProvinces = {
    'Marmara': [
      'Istanbul',
      'Ankara',
      'Bursa',
      'Edirne',
      'Kocaeli',
      'Tekirdağ',
      'Sakarya',
      'Çanakkale',
      'Balıkesir',
      'Yalova',
      'Kırklareli',
      'Bilecik'
    ],

    'Ege': [
      'Izmir',
      'Aydın',
      'Muğla',
      'Manisa',
      'Denizli',
      'Uşak',
      'Kütahya',
      'Afyonkarahisar'
    ],
    'Akdeniz': [
      'Antalya',
      'Adana',
      'Mersin',
      'Hatay',
      'Isparta',
      'Burdur',

      'Osmaniye',
      'Kahramanmaraş'
    ],
    'İç Anadolu': [
      'Ankara',
      'Konya',
      'Kayseri',
      'Eskişehir',
      'Sivas',
      'Aksaray',
      'Kırıkkale',
      'Kırşehir',
      'Nevşehir',
      'Niğde',
      'Yozgat',
      'Çankırı',
      'Karaman'

    ],
    'Karadeniz': [
      'Trabzon',
      'Samsun',
      'Ordu',
      'Giresun',
      'Rize',
      'Artvin',
      'Zonguldak',
      'Sinop',
      'Kastamonu',
      'Amasya',
      'Tokat',
      'Bayburt',
      'Bartın',
      'Karabük',
      'Düzce',

      'Bolu'
    ],
    'Doğu Anadolu': [
      'Erzurum',
      'Erzincan',
      'Kars',
      'Ağrı',
      'Van',
      'Malatya',
      'Elazığ',
      'Bingöl',
      'Tunceli',
      'Muş',
      'Bitlis',
      'Hakkari',
      'Ardahan',
      'Iğdır'

    ],
    'Güneydoğu Anadolu': [
      'Gaziantep',
      'Şanlıurfa',
      'Diyarbakır',
      'Mardin',
      'Adıyaman',
      'Batman',
      'Siirt',
      'Şırnak',
      'Kilis'
    ],
  };
  static String? getRegionForProvince(String province) {
    for (var entry in regionToProvinces.entries) {
      if (entry.value.any((p) => p.toLowerCase() == province.toLowerCase())) {
        return entry.key;
      }
    }
    return null;
  }

  static List<String> getProvincesForRegion(String region) {
    return regionToProvinces[region] ?? [];
  }

  static List<String> getAllRegions() {
    return regionToProvinces.keys.toList();
  }

  static List<String> getAllProvinces() {
    return regionToProvinces.values.expand((x) => x).toList();
  }
}

class RadioApiService {
  static const String _baseUrl = 'http://all.api.radio-browser.info';
  static const String _jsonFormat = '/json';
// DÜZELTME 1: Tüm radyoları tekrar tekrar çekmemek için
  // önbellek (cache) ekliyoruz.
  List<RadioStation>? _allStationsCache;
  bool _isFetching = false;
// Aynı anda birden fazla istek atılmasını engeller

  Future<List<RadioStation>> getAllTurkishRadios() async {
    // Önbellek doluysa, API'ye gitmeden önbellekten döndür
    if (_allStationsCache != null && _allStationsCache!.isNotEmpty) {
      print('🇹🇷 Tüm Türkiye radyoları CACHE\'den getirildi: ${_allStationsCache!.length} radyo');
      return _allStationsCache!;
    }

    // Zaten bir istek varsa, bitmesini bekle (kısa bir süre)
    if (_isFetching) {
      await Future.delayed(const Duration(milliseconds: 200));
      return getAllTurkishRadios(); // Tekrar çağır (artık cache dolu olabilir)
    }

    try {
      _isFetching = true;
// İstek başladı
      print('🇹🇷 Tüm Türkiye radyoları getiriliyor (countrycode=TR ile)...');
// 'limit=500' makul bir sayı, API'nin kaldırabileceği bir üst limit
      final response = await http.get(
        Uri.parse('$_baseUrl$_jsonFormat/stations/search?countrycode=TR&limit=5000'),
        headers: {'User-Agent': 'TurkiyeRadyoApp/1.0.0'},
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        List<RadioStation> stations =
        data.map((json) => RadioStation.fromJson(json)).toList();
// *** YENİ: RADYOLARI FİLTRELE ***
        final int originalCount = stations.length;
        stations = _filterValidStations(stations);

        // Alfabetik sırala
        stations.sort((a, b) => a.name.compareTo(b.name));
        print('✅ Tüm Türkiye radyoları yüklendi: ${stations.length} radyo');
        print('🗑️  Filtrelenen radyo sayısı: ${originalCount - stations.length}');

        _allStationsCache = stations;
// Önbelleği doldur
        _isFetching = false;
// İstek bitti
        return stations;
      } else {
        throw Exception('API hatası: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Tüm Türkiye radyoları yüklenemedi: $e');
      _isFetching = false; // Hata durumunda kilidi aç
      return [];
    }
  }

  // *** YENİ: GEÇERLİ RADYOLARI FİLTRELEME METODU ***
  List<RadioStation> _filterValidStations(List<RadioStation> stations) {
    return stations.where((station) {
      // 1. Boş URL kontrolü
      if (station.url.isEmpty) {
        return false;
      }

      // 2. Boş isim kontrolü
      if (station.name.isEmpty || station.name == 'null' || station.name.trim().isEmpty) {
        return false;
      }


// 3. Geçersiz URL formatı kontrolü
      if (!station.url.startsWith('http')) {
        return false;
      }

      // 4. URL uzunluğu kontrolü (çok kısa URL'ler genelde geçersiz)
      if (station.url.length < 10) {
        return false;
      }

      // 5. URL'de geçersiz karakter kontrolü
      if (station.url.contains(' ')) {
        return false;

      }

      // 6. Şüpheli URL'ler (localhost, test, example)
      final lowerUrl = station.url.toLowerCase();
      if (lowerUrl.contains('localhost') ||
          lowerUrl.contains('127.0.0.1') ||
          lowerUrl.contains('example.com') ||
          lowerUrl.contains('test.com') ||
          lowerUrl.contains('placeholder')) {
        return false;
      }

      // 7. Çok uzun URL'ler (genelde geçersiz)
      if (station.url.length > 500) {
        return false;
      }

      // 8. UUID kontrolü (boş UUID'ler)
      if (station.stationuuid.isEmpty) {
        return false;
      }

      return true;
    }).toList();
  }

  // *** YENİ: SADECE ÇALIŞAN RADYOLARI GETİR ***
  Future<List<RadioStation>> getWorkingTurkishRadios() async {
    try {
      print('🔧 Sadece çalışan radyolar getiriliyor...');
      final response = await http.get(
        Uri.parse('$_baseUrl$_jsonFormat/stations/search?countrycode=TR&lastCheckOk=true&limit=300'),
        headers: {'User-Agent': 'TurkiyeRadyoApp/1.0.0'},
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        List<RadioStation> stations = data.map((json) => RadioStation.fromJson(json)).toList();

        // Ek filtreleme
        final int originalCount = stations.length;
        stations = _filterValidStations(stations);
        stations.sort((a, b) => a.name.compareTo(b.name));

        print('✅ Çalışan Türk radyoları yüklendi: ${stations.length} radyo');
        print('🗑️  Filtrelenen çalışan radyo sayısı: ${originalCount - stations.length}');
        return stations;
      }
      return [];
    } catch (e) {
      print('❌ Çalışan radyolar yüklenemedi: $e');
      return await getAllTurkishRadios();
// Fallback
    }
  }

  // DÜZELTME 2: İl radyoları fonksiyonu artık API'ye gitmeyecek.
// Bunun yerine TÜM radyoları getirecek ve uygulama içinde filtreleyecek.
  Future<List<RadioStation>> getRadiosByProvince(String province) async {
    try {
      print('🏙️ İl radyoları getiriliyor: $province (Tüm liste filtreleniyor)');
      if (province.isEmpty) {
        return await getWorkingTurkishRadios();
// Çalışan radyoları getir
      }

      // 1. Tüm radyoları (cache'den veya API'den) getir
      final List<RadioStation> allStations = await getWorkingTurkishRadios();
// 2. Aranacak il adını normalleştir (örn: "Konya" -> "konya")
      String searchProvince = _normalizeProvinceName(province).toLowerCase();
// 3. Listeyi uygulama içinde filtrele
      final List<RadioStation> stations = allStations.where((station) {
        // Radyo verisindeki il adını da normalleştir
        String stationState = _normalizeProvinceName(station.state).toLowerCase();
        // Eşleşenleri bul
        return stationState == searchProvince;
      }).toList();
// (Alfabetik sıralama ana listede yapıldığı için burada tekrar gerekmez)

      print('✅ $province radyoları yüklendi (filtrelendi): ${stations.length} radyo');
      return stations;

    } catch (e) {
      print('❌ $province radyoları yüklenemedi: $e');
      return [];
    }
  }

  // DÜZELTME 3: Bölge radyoları da artık API'ye gitmeyecek.
  // Tek bir "getAll" çağrısı yapıp filtreleyecek.
  Future<List<RadioStation>> getRadiosByRegion(String region) async {
    try {
      print('🌍 Bölge radyoları getiriliyor: $region (Tüm liste filtreleniyor)');
      if (region == 'Tüm Türkiye') {
        return await getWorkingTurkishRadios();
// Çalışan radyoları getir
      }

      // 1. Bölgedeki illeri al ve normalleştir (örn: "İç Anadolu")
      final Set<String> provincesInRegion = RegionService.getProvincesForRegion(region)
          .map((p) => _normalizeProvinceName(p).toLowerCase())
          .toSet();
// Set, hızlı arama sağlar

      print('📍 Bölgedeki iller (normalize): $provincesInRegion');
      if (provincesInRegion.isEmpty) {
        return await getWorkingTurkishRadios();
// Hata varsa çalışanları göster
      }

      // 2. TÜM radyoları BİR KEZ getir (cache'den)
      final List<RadioStation> allStations = await getWorkingTurkishRadios();
// 3. Listeyi uygulama içinde filtrele
      final List<RadioStation> stations = allStations.where((station) {
        String stationState = _normalizeProvinceName(station.state).toLowerCase();
        // Radyonun ili, bölgedeki iller listesinde var mı?
        return provincesInRegion.contains(stationState);
      }).toList();
      print('🎯 $region bölgesi toplam: ${stations.length} radyo');
      return stations;

    } catch (e) {
      print('❌ Bölge radyoları yüklenemedi: $e');
      return await getWorkingTurkishRadios(); // Hata durumunda çalışanları göster
    }
  }

  Future<List<RadioStation>> searchRadiosByName(String query) async {
    try {
      print('🔍 Radyo arama: $query');
// Arama fonksiyonu API'de kalabilir, çünkü bu tüm listeyi çekmekten
      // daha hızlıdır ve genellikle çalışır.
      final response = await http.get(
        Uri.parse('$_baseUrl$_jsonFormat/stations/search?name=$query&countrycode=TR&limit=1000'),
        headers: {'User-Agent': 'TurkiyeRadyoApp/1.0.0'},
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final List<RadioStation> stations =
        data.map((json) => RadioStation.fromJson(json)).toList();
// Filtreleme ekle
        final filteredStations = _filterValidStations(stations);
        print('✅ Arama sonucu: ${filteredStations.length} radyo (${stations.length - filteredStations.length} filtrelendi)');
        return filteredStations;
      } else {
        throw Exception('Arama hatası: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Radyo arama başarısız: $e');
      return [];
    }
  }

  Future<bool> testConnection() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl$_jsonFormat/stations/search?countrycode=TR&limit=1000'),
        headers: {'User-Agent': 'TurkiyeRadyoApp/1.0.0'},
      );
      return response.statusCode == 200;
    } catch (e) {
      print('❌ API bağlantı testi başarısız: $e');
      return false;
    }
  }

  // **** YENİ METOT (ÖNERİLEN) ****
  List<RadioStation> _getManualStations() {
    return [
      // TRT Radyoları
      RadioStation(
        stationuuid: 'manual_trt_fm',
        name: 'TRT FM',
        url: 'https://trtcanlitv-lh.akamaihd.net/i/TRTFM_1@181845/master.m3u8',
        urlResolved: 'https://trtcanlitv-lh.akamaihd.net/i/TRTFM_1@181845/master.m3u8',
        homepage: 'https://www.trt.net.tr',
        favicon: 'https://www.trt.net.tr/favicon.ico',
        tags: 'trt,public,news',
        country: 'Turkey',
        countrycode: 'TR',
        state: 'Ankara',
        language: 'Turkish',
        votes: 1000,
        negativevotes: 0,
        clickcount: 5000,
        clicktrend: 10,
        codec: 'MP3',
        bitrate: 128,
        changeuuid: 'manual_trt_fm',
        hls: true,
        lastCheckOk: true,
        lastCheckTime: DateTime.now().millisecondsSinceEpoch,
        lastCheckOkTime: DateTime.now().millisecondsSinceEpoch,
        lastLocalCheckTime: DateTime.now().millisecondsSinceEpoch,
        languageCodes: 'tr',
      ),

      // Diğer popüler radyolar...
      RadioStation(
        stationuuid: 'manual_kral_pop',
        name: 'Kral Pop',
        url: 'https://radyo.duhnet.tv/S2/KralPop',
        urlResolved: 'https://radyo.duhnet.tv/S2/KralPop',
        homepage: 'https://kralpop.com.tr',
        favicon: 'https://kralpop.com.tr/favicon.ico',
        tags: 'pop,music,turkish',
        country: 'Turkey',
        countrycode: 'TR',
        state: 'Istanbul',
        language: 'Turkish',
        votes: 800,
        negativevotes: 0,
        clickcount: 4000,
        clicktrend: 8,
        codec: 'MP3',
        bitrate: 128,
        changeuuid: 'manual_kral_pop',
        hls: false,
        lastCheckOk: true,
        lastCheckTime: DateTime.now().millisecondsSinceEpoch,
        lastCheckOkTime: DateTime.now().millisecondsSinceEpoch,
        lastLocalCheckTime: DateTime.now().millisecondsSinceEpoch,
        languageCodes: 'tr',
      ),

      // Daha fazla radyo ekleyebilirsiniz...
      RadioStation(
        stationuuid: 'manual_power_turk',
        name: 'Power Türk',
        url: 'https://listen.powerapp.com.tr/powerturk/mpeg/icecast.audio',
        urlResolved: 'https://listen.powerapp.com.tr/powerturk/mpeg/icecast.audio',
        homepage: 'https://powerturk.com',
        favicon: 'https://powerturk.com/favicon.ico',
        tags: 'pop,music,turkish',
        country: 'Turkey',
        countrycode: 'TR',
        state: 'Istanbul',
        language: 'Turkish',
        votes: 750,
        negativevotes: 0,
        clickcount: 3500,
        clicktrend: 7,
        codec: 'MP3',
        bitrate: 128,
        changeuuid: 'manual_power_turk',
        hls: false,
        lastCheckOk: true,
        lastCheckTime: DateTime.now().millisecondsSinceEpoch,
        lastCheckOkTime: DateTime.now().millisecondsSinceEpoch,
        lastLocalCheckTime: DateTime.now().millisecondsSinceEpoch,
        languageCodes: 'tr',
      ),

      RadioStation(
        stationuuid: 'manual_slow_turk',
        name: 'Slow Türk',
        url: 'https://radyo.duhnet.tv/S2/SlowTürk',
        urlResolved: 'https://radyo.duhnet.tv/S2/SlowTürk',
        homepage: 'https://slowturk.com',
        favicon: 'https://slowturk.com/favicon.ico',
        tags: 'slow,music,turkish',
        country: 'Turkey',
        countrycode: 'TR',
        state: 'Istanbul',
        language: 'Turkish',
        votes: 600,
        negativevotes: 0,
        clickcount: 3000,
        clicktrend: 6,
        codec: 'MP3',
        bitrate: 128,
        changeuuid: 'manual_slow_turk',
        hls: false,
        lastCheckOk: true,
        lastCheckTime: DateTime.now().millisecondsSinceEpoch,
        lastCheckOkTime: DateTime.now().millisecondsSinceEpoch,
        lastLocalCheckTime: DateTime.now().millisecondsSinceEpoch,
        languageCodes: 'tr',
      ),
    ];
  }

  // **** YENİ METOT (ÖNERİLEN) ****
  // Tüm kaynaklardan radyo getir
  Future<List<RadioStation>> getCompleteTurkishRadios() async {
    try {
      print('🎵 TÜM kaynaklardan Türk radyoları getiriliyor...');

      final List<RadioStation> allStations = [];

      // 1. Manuel eklenen radyolar
      allStations.addAll(_getManualStations());

      // 2. API'den çalışan radyolar
      // (getAllTurkishRadios() metodunu kullanıyoruz, o zaten cache'den getirecek)
      final apiStations = await getAllTurkishRadios();
      allStations.addAll(apiStations);

      // 3. Çakışmaları temizle (aynı URL veya isim)
      final uniqueStations = _removeDuplicateStations(allStations);

      // Sırala
      uniqueStations.sort((a, b) => a.name.compareTo(b.name));

      print('🎉 TÜM Türk radyoları hazır: ${uniqueStations.length} radyo');
      return uniqueStations;

    } catch (e) {
      print('❌ Tüm radyolar yüklenemedi: $e');
      return _getManualStations(); // Fallback olarak manuel listeyi döndür
    }
  }

  // **** YENİ METOT (ÖNERİLEN) ****
  // Çakışan radyoları temizle
  List<RadioStation> _removeDuplicateStations(List<RadioStation> stations) {
    final Map<String, RadioStation> uniqueMap = {};

    for (final station in stations) {
      // URL'ye göre benzersizlik kontrolü
      final key = station.url.toLowerCase().trim();
      if (!uniqueMap.containsKey(key) && key.isNotEmpty) {
        uniqueMap[key] = station;
      }
    }

    return uniqueMap.values.toList();
  }


  String _normalizeProvinceName(String province) {
    if (province.isEmpty) return "";
    final Map<String, String> replacements = {
      'İ': 'I',
      'ı': 'i',
      'ğ': 'g',
      'Ğ': 'G',
      'ü': 'u',
      'Ü': 'U',
      'ş': 's',
      'Ş': 'S',
      'ö': 'o',
      'Ö': 'O',
      'ç': 'c',
      'Ç': 'C',
    };
    String normalized = province;
    replacements.forEach((key, value) {
      normalized = normalized.replaceAll(key, value);
    });
    return normalized;
  }

  // Bu fonksiyon artık gereksiz çünkü 'getAll' zaten tekil bir liste getiriyor
  // ve filtreleme yapıyoruz.
  //Ama zararı da yok.
  List<RadioStation> _removeDuplicates(List<RadioStation> stations) {
    final Set<String> seenUrls = {};
    final List<RadioStation> uniqueStations = [];

    for (final station in stations) {
      if (!seenUrls.contains(station.stationuuid)) {
        seenUrls.add(station.stationuuid);
        uniqueStations.add(station);
      }
    }

    return uniqueStations;
  }

  // *** YENİ: Önbelleği temizleme metodu ***
  void clearCache() {
    _allStationsCache = null;
    print('🗑️ API önbelleği temizlendi');
  }

  // *** YENİ: Debug bilgisi ***
  void printDebugInfo() {
    if (_allStationsCache != null) {
      print('🐛 DEBUG - Önbellekte ${_allStationsCache!.length} radyo var');
      if (_allStationsCache!.isNotEmpty) {
        print('🐛 İlk 5 radyo:');
        for (int i = 0; i < (_allStationsCache!.length < 5 ? _allStationsCache!.length : 5); i++) {
          final station = _allStationsCache![i];
          print('   $i: ${station.name} - ${station.url}');
        }
      }
    } else {
      print('🐛 DEBUG - Önbellek boş');
    }
  }
}