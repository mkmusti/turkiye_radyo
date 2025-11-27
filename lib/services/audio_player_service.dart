// DOSYA: .\lib\services\audio_player_service.dart

import 'dart:async';
import 'dart:convert'; // Eklendi
import 'package:just_audio/just_audio.dart';
import 'package:audio_service/audio_service.dart';
import 'package:rxdart/rxdart.dart';
import 'package:audio_session/audio_session.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Eklendi
import 'package:turkiye_radyo/models/radio_station.dart';
import 'package:turkiye_radyo/services/recently_played_service.dart';

// EKLENDİ: Hafıza için anahtar
const String _kLastMediaItemKey = 'last_played_media_item';

class RadioAudioHandler extends BaseAudioHandler {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final RecentlyPlayedService _recentService = RecentlyPlayedService();
  List<MediaItem> _queue = [];
  int _queueIndex = -1;

  Timer? _sleepTimer;
  final BehaviorSubject<Duration?> _sleepTimerRemaining = BehaviorSubject.seeded(null);
  Stream<Duration?> get sleepTimerStream => _sleepTimerRemaining.stream;

  // EKLENDİ: Mini oynatıcı için son çalınan istasyonu tutan stream
  final BehaviorSubject<MediaItem?> lastPlayedMediaItem = BehaviorSubject.seeded(null);

  RadioAudioHandler() {
    _initializeAudioSession();
    _setupAudioPlayer();
    _loadLastPlayedStation(); // Eklendi
  }

  Future<void> _initializeAudioSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      print('✅ AudioSession başarıyla yapılandırıldı');
    } catch (e) {
      print('❌ AudioSession yapılandırma hatası: $e');
    }
  }

  void _setupAudioPlayer() {
    _audioPlayer.playbackEventStream.map(_transformEvent).pipe(playbackState);
    _audioPlayer.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        _audioPlayer.seek(Duration.zero);
        _audioPlayer.play();
      }
    });
// Hata durumlarını logla ama otomatik skip YAPMA
    _audioPlayer.playbackEventStream.listen((event) {
      if (event.processingState == ProcessingState.idle) {
        print('🔇 Player idle state - Kullanıcı manuel seçim yapmalı');
      }
    });
  }

  Future<void> playQueue(List<MediaItem> queue, int index) async {
    try {
      _queue = queue;
      _queueIndex = index;

      // AudioService'e listeyi bildir - DÜZELTİLDİ
      this.queue.value = _queue;
// Oynatmayı başlat
      await skipToQueueItem(index);
    } catch (e) {
      print('❌ playQueue hatası: $e');
    }
  }

  @override
  Future<void> play() async {
    try {
      // EKLENDİ: Oynatma tuşuna basıldığında mevcut bir istasyon yoksa
      // hafızadaki son istasyonu oynat.
      if (_audioPlayer.processingState == ProcessingState.idle &&
          lastPlayedMediaItem.value != null &&
          mediaItem.value == null) {

        final lastItem = lastPlayedMediaItem.value!;
        print('▶️ Hafızadaki son istasyon oynatılıyor: ${lastItem.title}');
        await playQueue([lastItem], 0);
        return;
      }

      await _audioPlayer.play();
      print('▶️ Oynatma başlatıldı');
    } catch (e) {
      print('❌ Oynatma hatası: $e');
    }
  }

  @override
  Future<void> pause() async {
    try {
      await _audioPlayer.pause();
      print('⏸️ Oynatma duraklatıldı');
    } catch (e) {
      print('❌ Duraklatma hatası: $e');
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _audioPlayer.stop();
      _sleepTimer?.cancel();
      _sleepTimerRemaining.add(null);
      print('⏹️ Oynatma durduruldu');
    } catch (e) {
      print('❌ Durdurma hatası: $e');
    }
  }

  @override
  Future<void> skipToNext() async {
    if (_queueIndex + 1 < _queue.length) {
      await skipToQueueItem(_queueIndex + 1);
    } else {
      print('⏭️ Son radyodayız, ileri gidilemez');
    }
  }

  @override
  Future<void> skipToPrevious() async {
    if (_queueIndex - 1 >= 0) {
      await skipToQueueItem(_queueIndex - 1);
    } else {
      print('⏮️ İlk radyodayız, geri gidilemez');
    }
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    print('🎯 skipToQueueItem çağrıldı: index=$index, queueLength=${_queue.length}');
    if (index < 0 || index >= _queue.length) {
      print('❌ HATA: Geçersiz index: $index');
      return;
    }

    try {
      _queueIndex = index;
      final mediaItem = _queue[_queueIndex];
// *** DÜZELTME: MediaItem'ı doğru şekilde güncelle ***
      this.mediaItem.add(mediaItem);
// DEBUG: Seçilen radyo bilgisi
      print('🎵 Seçilen radyo: ${mediaItem.title}');
      print('🔗 URL: ${mediaItem.extras!['url']}');
// URL kontrolü - BOŞ URL'yi engelle
      final url = mediaItem.extras!['url'] as String;
      if (url.isEmpty) {
        print('❌ HATA: Boş URL - radyo çalınamaz');
        playbackState.add(playbackState.value.copyWith(
          processingState: AudioProcessingState.error,
        ));
        return;
      }

      // Son Dinlenenler listesine ekle
      try {
        final station = RadioStation.fromMediaItem(mediaItem);
        await _recentService.addRecent(station);
        print('✅ Son dinlenenlere eklendi: ${station.name}');

        // EKLENDİ: Mini oynatıcı için hafızaya kaydet
        await _saveLastPlayedStation(station);

      } catch (e) {
        print('❌ Son dinlenenlere eklenirken hata: $e');
      }

      // *** DEĞİŞİKLİK: Önce tamamen durdur ***
      await _audioPlayer.stop();
// Kısa bekleme süresi
      await Future.delayed(const Duration(milliseconds: 300));
// Yeni sesi çal
      print('🔗 URL yükleniyor: $url');
      try {
        // *** DEĞİŞİKLİK: setAudioSource kullan ***
        await _audioPlayer.setAudioSource(
          AudioSource.uri(Uri.parse(url)),
        );
        print('📥 URL başarıyla yüklendi');

        // Oynatmayı başlat
        await _audioPlayer.play();
        print('▶️ Radyo çalınıyor: ${mediaItem.title}');
      } catch (e) {
        print("❌ Radyo çalınamadı: $e");
// Hata durumunda kullanıcıyı bilgilendir
        playbackState.add(playbackState.value.copyWith(
          processingState: AudioProcessingState.error,
        ));
        print('💡 Bu radyo şu anda çalışmıyor olabilir');
      }

    } catch (e) {
      print("❌ skipToQueueItem hatası: $e");
      playbackState.add(playbackState.value.copyWith(
        processingState: AudioProcessingState.error,
      ));
      print('💡 Kullanıcı manuel olarak başka radyo seçmeli');
    }
  }

  // EKLENDİ: Son çalınan istasyonu hafızaya kaydeder
  Future<void> _saveLastPlayedStation(RadioStation station) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stationJson = json.encode(station.toJson());
      await prefs.setString(_kLastMediaItemKey, stationJson);
      print('💾 Son istasyon hafızaya kaydedildi: ${station.name}');
      // Mini oynatıcı stream'ini de güncelle
      lastPlayedMediaItem.add(station.toMediaItem());
    } catch (e) {
      print('❌ Son istasyon kaydedilemedi: $e');
    }
  }

  // EKLENDİ: Uygulama açılırken son istasyonu yükler
  Future<void> _loadLastPlayedStation() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stationJson = prefs.getString(_kLastMediaItemKey);
      if (stationJson != null) {
        final station = RadioStation.fromJson(json.decode(stationJson));
        lastPlayedMediaItem.add(station.toMediaItem());
        print('💿 Son istasyon hafızadan yüklendi: ${station.name}');
      }
    } catch (e) {
      print('❌ Son istasyon yüklenemedi: $e');
    }
  }

  @override
  Future<void> setVolume(double volume) async {
    try {
      await _audioPlayer.setVolume(volume);
    } catch (e) {
      print('❌ Ses ayarı hatası: $e');
    }
  }

  void setSleepTimer(Duration? duration) {
    _sleepTimer?.cancel();
    if (duration == null || duration.inMinutes == 0) {
      _sleepTimerRemaining.add(null);
      print('⏰ Uyku Zamanlayıcı Kapatıldı');
    } else {
      print('⏰ Uyku Zamanlayıcı ${duration.inMinutes} dakika olarak ayarlandı');
      _sleepTimerRemaining.add(duration);
      _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        final newRemaining = duration - Duration(seconds: timer.tick);
        _sleepTimerRemaining.add(newRemaining);

        if (newRemaining.inSeconds <= 0) {
          timer.cancel();
          print('⏰ Uyku Zamanlayıcı süresi doldu');
          stop();
        }
      });
    }
  }

  PlaybackState _transformEvent(PlaybackEvent event) {
    return PlaybackState(
      controls: [
        MediaControl.pause,
        if (_queueIndex > 0) MediaControl.skipToPrevious,
        if (_queueIndex + 1 < _queue.length) MediaControl.skipToNext,
      ],
      systemActions: {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
      },

      androidCompactActionIndices: const [0, 1, 2],
      processingState: const {
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[_audioPlayer.processingState]!,
      playing: _audioPlayer.playing,
      updatePosition: _audioPlayer.position,
      bufferedPosition: _audioPlayer.bufferedPosition,
      speed: _audioPlayer.speed,
      queueIndex:
      _queueIndex,
    );
  }

  // Cleanup metodu
  @override
  Future<void> onTaskRemoved() async {
    print('🔴 Uygulama görevden kaldırıldı');
    await stop();
    return super.onTaskRemoved();
  }

  // Dispose metodu
  Future<void> dispose() async {
    _sleepTimer?.cancel();
    _sleepTimerRemaining.close();
    lastPlayedMediaItem.close(); // Eklendi
    await _audioPlayer.dispose();
  }
}