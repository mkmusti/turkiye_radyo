import 'package:audio_service/audio_service.dart'; // Eklendi

class RadioStation {
  final String stationuuid;
  final String name;
  final String url;
  final String urlResolved;
  final String homepage;
  final String favicon;
  final String tags;
  final String country;
  final String countrycode;
  final String state;
  final String language;
  final int votes;
  final int negativevotes;
  final int clickcount;
  final int clicktrend;
  final String codec;
  final int bitrate;
  final String changeuuid;
  final bool hls;
  final bool lastCheckOk;
  final int lastCheckTime;
  final int lastCheckOkTime;
  final int lastLocalCheckTime;
  final String languageCodes;

  RadioStation({
    required this.stationuuid,
    required this.name,
    required this.url,
    required this.urlResolved,
    required this.homepage,
    required this.favicon,
    required this.tags,
    required this.country,
    required this.countrycode,
    required this.state,
    required this.language,
    required this.votes,
    required this.negativevotes,
    required this.clickcount,
    required this.clicktrend,
    required this.codec,
    required this.bitrate,
    required this.changeuuid,
    required this.hls,
    required this.lastCheckOk,
    required this.lastCheckTime,
    required this.lastCheckOkTime,
    required this.lastLocalCheckTime,
    required this.languageCodes,
  });

  factory RadioStation.fromJson(Map<String, dynamic> json) {
    return RadioStation(
      stationuuid: json['stationuuid']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Bilinmeyen Radyo',
      url: json['url']?.toString() ?? '',
      urlResolved:
      json['url_resolved']?.toString() ?? json['url']?.toString() ?? '',
      homepage: json['homepage']?.toString() ?? '',
      favicon: json['favicon']?.toString() ?? '',
      tags: json['tags']?.toString() ?? '',
      country: json['country']?.toString() ?? '',
      countrycode: json['countrycode']?.toString() ?? '',
      state: json['state']?.toString() ?? '',
      language: json['language']?.toString() ?? '',
      votes: _parseInt(json['votes']),
      negativevotes: _parseInt(json['negativevotes']),
      clickcount: _parseInt(json['clickcount']),
      clicktrend: _parseInt(json['clicktrend']),
      codec: json['codec']?.toString() ?? 'MP3',
      bitrate: _parseInt(json['bitrate']),
      changeuuid: json['changeuuid']?.toString() ?? '',
      hls: _parseBool(json['hls']),
      lastCheckOk: _parseBool(json['lastcheckok']),
      lastCheckTime: _parseInt(json['lastchecktime']),
      lastCheckOkTime: _parseInt(json['lastcheckoktime']),
      lastLocalCheckTime: _parseInt(json['lastlocalchecktime']),
      languageCodes: json['languagecodes']?.toString() ?? '',
    );
  }

  static int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    if (value is double) return value.toInt();
    return 0;
  }

  static bool _parseBool(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    if (value is int) return value == 1;
    if (value is String) {
      return value.toLowerCase() == 'true' || value == '1';
    }
    return false;
  }

  Map<String, dynamic> toJson() {
    return {
      'stationuuid': stationuuid,
      'name': name,
      'url': url,
      'url_resolved': urlResolved,
      'homepage': homepage,
      'favicon': favicon,
      'tags': tags,
      'country': country,
      'countrycode': countrycode,
      'state': state,
      'language': language,
      'votes': votes,
      'negativevotes': negativevotes,
      'clickcount': clickcount,
      'clicktrend': clicktrend,
      'codec': codec,
      'bitrate': bitrate,
      'changeuuid': changeuuid,
      'hls': hls,
      'lastcheckok': lastCheckOk,
      'lastchecktime': lastCheckTime,
      'lastcheckoktime': lastCheckOkTime,
      'lastlocalchecktime': lastLocalCheckTime,
      'languagecodes': languageCodes,
    };
  }

  String get playableUrl => urlResolved.isNotEmpty ? urlResolved : url;
  bool get isWorking => lastCheckOk && url.isNotEmpty;
  String get qualityInfo => bitrate > 0
      ? '${codec.toUpperCase()} • ${bitrate}kbps'
      : codec.isNotEmpty
      ? codec.toUpperCase()
      : 'MP3';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
          other is RadioStation &&
              runtimeType == other.runtimeType &&
              stationuuid == other.stationuuid;

  @override
  int get hashCode => stationuuid.hashCode;

  @override
  String toString() {
    return 'RadioStation{name: $name, state: $state, url: $playableUrl}';
  }

  // YENİ EKLENDİ: AudioService'in anlayacağı formata çevir
  MediaItem toMediaItem() {
    return MediaItem(
      id: stationuuid,
      title: name,
      artist: state.isNotEmpty ? state : 'Canlı Yayın',
      artUri: favicon.isNotEmpty ? Uri.tryParse(favicon) : null,
      extras: {'url': playableUrl},
    );
  }

  // YENİ EKLENDİ: Tersi (MediaItem'dan RadioStation'a)
  factory RadioStation.fromMediaItem(MediaItem item) {
    return RadioStation(
      stationuuid: item.id,
      name: item.title,
      state: item.artist ?? '',
      favicon: item.artUri?.toString() ?? '',
      // Diğer alanlar AudioService için gerekmediğinden boş/varsayılan olabilir
      url: item.extras?['url'] ?? '',
      urlResolved: item.extras?['url'] ?? '',
      homepage: '',
      tags: '',
      country: '',
      countrycode: '',
      language: '',
      votes: 0,
      negativevotes: 0,
      clickcount: 0,
      clicktrend: 0,
      codec: 'MP3',
      bitrate: 0,
      changeuuid: '',
      hls: false,
      lastCheckOk: true,
      lastCheckTime: 0,
      lastCheckOkTime: 0,
      lastLocalCheckTime: 0,
      languageCodes: '',
    );
  }
}