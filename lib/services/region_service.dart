class RegionService {
  static final Map<String, List<String>> regionToProvinces = {
    'Marmara': ['Istanbul', 'Ankara', 'Izmir', 'Bursa', 'Edirne', 'Kocaeli', 'Tekirdağ'],
    'Ege': ['Izmir', 'Aydın', 'Muğla', 'Manisa', 'Denizli', 'Uşak'],
    'Akdeniz': ['Antalya', 'Adana', 'Mersin', 'Hatay', 'Isparta', 'Burdur'],
    'İç Anadolu': ['Ankara', 'Konya', 'Kayseri', 'Eskişehir', 'Sivas', 'Aksaray'],
    'Karadeniz': ['Trabzon', 'Samsun', 'Ordu', 'Giresun', 'Rize', 'Artvin'],
    'Doğu Anadolu': ['Erzurum', 'Erzincan', 'Kars', 'Ağrı', 'Van', 'Malatya'],
    'Güneydoğu Anadolu': ['Gaziantep', 'Şanlıurfa', 'Diyarbakır', 'Mardin', 'Adıyaman'],
  };

  static String? getRegionForProvince(String province) {
    for (var entry in regionToProvinces.entries) {
      if (entry.value.contains(province)) {
        return entry.key;
      }
    }
    return null;
  }

  static List<String> getProvincesForRegion(String region) {
    return regionToProvinces[region] ?? [];
  }
}