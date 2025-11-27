// DOSYA: .\lib\screens\player_screen.dart

import 'dart:ui'; // BackdropFilter için
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:turkiye_radyo/models/radio_station.dart';
import 'package:turkiye_radyo/services/audio_player_service.dart';
import 'package:turkiye_radyo/services/favorites_service.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart'; // YENİ EKLENDİ

import 'package:turkiye_radyo/models/visualization_type.dart';
import 'package:turkiye_radyo/widgets/spectrum_analyzer.dart';
import 'package:turkiye_radyo/widgets/vu_meter.dart';


class PlayerScreen extends StatefulWidget {
  const PlayerScreen({Key? key}) : super(key: key);
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  final FavoritesService _favoritesService = FavoritesService();
  double _volume = 1.0;
  bool _showVolumeSlider = false; // Volume slider görünürlüğü
  VisualizationType _visualizationType = VisualizationType.spectrum;

  // **** YENİ: REKLAM KODLARI ****
  BannerAd? _bannerAd;
  bool _isBannerLoaded = false;
  final String _adUnitId = 'ca-app-pub-6890807918605748/2381305695';
  @override
  void initState() {
    super.initState();
    _checkAndShowBatteryWarning();
    _loadBannerAd(); // YENİ EKLENDİ
  }

  // **** YENİ: REKLAM YÜKLEME METODU ****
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

  // **** YENİ: REKLAM İÇİN DISPOSE ****
  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  // Pil uyarısını kontrol eder ve gösterir
  Future<void> _checkAndShowBatteryWarning() async {
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      bool hasShownWarning = prefs.getBool('has_shown_battery_warning') ?? false;

      if (!hasShownWarning) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor.withOpacity(0.9),
            title: Row(
              children: [
                Icon(Icons.battery_alert_rounded, color: Colors.orange[400]),
                const SizedBox(width: 10),
                const Text('Önemli Uyarı'),
              ],
            ),
            content: const Text(
                'Radyonun ekran kapalıyken (arka planda) kesilmemesi için, lütfen telefonunuzun Ayarlar > Uygulamalar > Türkiye Radyoları > Pil bölümünden "Kısıtlama Yok" veya "Arka plan etkinliğine izin ver" seçeneğini seçin.'
            ),
            actions: [
              TextButton(
                child: const Text('Anladım'),
                onPressed: () {
                  prefs.setBool('has_shown_battery_warning', true);
                  Navigator.of(dialogContext).pop();
                },
              ),
            ],
          ),
        );
      }
    } catch (e) {
      print('Pil uyarısı gösterilirken hata oluştu: $e');
    }
  }


  @override
  Widget build(BuildContext context) {
    final audioHandler = Provider.of<RadioAudioHandler>(context);

    final Color glassColor = Colors.white.withOpacity(0.15);
    final Color glassBorderColor = Colors.white.withOpacity(0.2);

    return StreamBuilder<MediaItem?>(
      stream: audioHandler.mediaItem,
      builder: (context, mediaItemSnapshot) {
        final mediaItem = mediaItemSnapshot.data;
        final station = (mediaItem != null)
            ? RadioStation.fromMediaItem(mediaItem)
            : RadioStation(
            stationuuid: '',
            name: 'Yükleniyor...',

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
            codec: '',
            bitrate: 0,

            changeuuid: '',
            hls: false,
            lastCheckOk: false,
            lastCheckTime: 0,
            lastCheckOkTime: 0,
            lastLocalCheckTime: 0,
            languageCodes: '');

        return Scaffold(
          extendBodyBehindAppBar: true,

          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: const Text('Radyo Çalar'),
            actions: [
              IconButton(
                icon: Icon(
                  _visualizationType == VisualizationType.none
                      ? Icons.bar_chart_outlined
                      : Icons.bar_chart,
                  color: _visualizationType != VisualizationType.none
                      ? Theme.of(context).colorScheme.secondary
                      : Colors.white,
                ),
                tooltip: 'Görselleştiriciyi Değiştir',
                onPressed: () {
                  setState(() {
                    if (_visualizationType == VisualizationType.none) {
                      _visualizationType = VisualizationType.spectrum;
                    } else if (_visualizationType == VisualizationType.spectrum) {
                      _visualizationType = VisualizationType.vuMeter;
                    } else {
                      _visualizationType = VisualizationType.none;
                    }
                  });
                },
              ),

              StreamBuilder<Duration?>(

                stream: audioHandler.sleepTimerStream,
                builder: (context, snapshot) {
                  final remaining = snapshot.data;
                  final bool isActive =
                      remaining != null && remaining.inSeconds > 0;
                  String timerText = '';
                  if (isActive) {
                    timerText =
                    '${remaining.inMinutes}:${(remaining.inSeconds % 60).toString().padLeft(2, '0')}';
                  }

                  return TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor:
                      isActive ? Theme.of(context).colorScheme.secondary : Colors.white,

                    ),
                    icon: Icon(isActive ? Icons.alarm_on : Icons.alarm),
                    label: Text(isActive ? timerText : ''),
                    onPressed: () =>

                        _showSleepTimerOptions(context, audioHandler),
                  );
                },
              ),
              FutureBuilder<bool>(
                future: _favoritesService.isFavorite(station.stationuuid),
                builder: (context, favSnapshot) {
                  final isFavorite
                  = favSnapshot.data ?? false;
                  return IconButton(
                    icon: Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border),
                    color: isFavorite ? Colors.red : Colors.white,

                    onPressed: () {
                      _toggleFavorite(station, isFavorite);
                    },
                  );
                },

              ),
            ],
          ),
          body: Stack(
            children: [
              // Arka plan (Blurred wallpaper)
              if (station.favicon.isNotEmpty)

                Container(
                  decoration: BoxDecoration(
                    image: DecorationImage(
                      image: NetworkImage(station.favicon),
                      fit: BoxFit.cover,

                    ),
                  ),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 15.0, sigmaY: 15.0),
                    child: Container(

                      color: Colors.black.withOpacity(0.5),
                    ),
                  ),
                )
              else
                Container(

                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,

                      colors: [
                        Theme.of(context).primaryColor.withOpacity(0.8),
                        Theme.of(context).scaffoldBackgroundColor,
                      ],
                    ),

                  ),
                ),

              // İçerik
              StreamBuilder<PlaybackState>(
                stream: audioHandler.playbackState,
                builder: (context, playbackStateSnapshot) {

                  final playbackState = playbackStateSnapshot.data;
                  final isLoading =
                      playbackState?.processingState ==
                          AudioProcessingState.loading ||
                          playbackState?.processingState ==
                              AudioProcessingState.buffering;
                  final isPlaying = playbackState?.playing ?? false;
                  final isError = playbackState?.processingState ==
                      AudioProcessingState.error;

                  return SafeArea(
                    child: Column(
                      children: [
                        const SizedBox(height: kToolbarHeight + 20),


                        // Radyo logosu
                        Container(
                          width: 200,
                          height: 200,

                          decoration: BoxDecoration(
                            color: glassColor,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: glassBorderColor, width: 1.5),
                            boxShadow: [

                              BoxShadow(
                                color: Colors.black.withOpacity(0.3),
                                blurRadius: 20,

                                offset: const Offset(0, 10),
                              ),
                            ],

                            image: station.favicon.isNotEmpty
                                ? DecorationImage(
                              image: NetworkImage(station.favicon),

                              fit: BoxFit.cover,
                            )
                                : null,
                          ),
                          clipBehavior: Clip.antiAlias,

                          child: station.favicon.isEmpty
                              ?
                          _buildDefaultIcon()
                              : null,
                        ),
                        const SizedBox(height: 32),


                        // Radyo adı
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(

                            station.name,
                            textAlign: TextAlign.center,
                            style: const TextStyle(

                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              shadows: [

                                Shadow(blurRadius: 5, color: Colors.black)
                              ],
                            ),

                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),

                        const SizedBox(height: 8),

                        // Radyo bilgisi
                        Text(

                          station.state.isNotEmpty
                              ?
                          '📍 ${station.state}'
                              : '📻 Canlı Yayın',
                          style: const TextStyle(
                            color: Colors.white70,

                            fontSize: 16,
                            shadows: [
                              Shadow(blurRadius: 3, color: Colors.black)

                            ],
                          ),
                        ),

                        // Station sayacı

                        if (playbackState != null &&
                            (playbackState.queueIndex ?? 0) >= 0 &&
                            audioHandler.queue.value.isNotEmpty)

                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              '${(playbackState.queueIndex ?? 0) + 1}/${audioHandler.queue.value.length}',

                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 14,

                              ),
                            ),
                          ),


                        // Yükleniyor, Hata veya Görselleştirici
                        if (isLoading == true)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 40.0),

                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [

                                CircularProgressIndicator(color: Colors.white),
                                SizedBox(height: 16),
                                Text(

                                  'Radyo yükleniyor...',
                                  style: TextStyle(color: Colors.white),
                                ),

                              ],
                            ),
                          )
                        else if (isError == true && isPlaying == false)
                          _buildErrorWidget()
                        else
                          _buildVisualizer(isPlaying),


                        const Spacer(),

                        Padding(

                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),

                            height: _showVolumeSlider ?
                            60 : 0,
                            child: _showVolumeSlider
                                ?
                            Row(
                              children: [
                                const Icon(Icons.volume_down,

                                    color: Colors.white, size: 20),
                                Expanded(
                                  child: Slider(

                                    value: _volume,
                                    activeColor: Colors.white,
                                    inactiveColor: Colors.white30,

                                    onChanged: (value) {
                                      setState(() => _volume = value);
                                      audioHandler.setVolume(value);

                                    },
                                  ),

                                ),
                                const Icon(Icons.volume_up,
                                    color: Colors.white, size: 20),

                                Text(
                                  '${(_volume * 100).round()}%',
                                  style: const TextStyle(

                                    color: Colors.white,
                                    fontSize: 14,
                                  ),

                                ),
                              ],
                            )

                                : const SizedBox.shrink(),
                          ),
                        ),

                        const SizedBox(height: 20),


                        // OYNATMA KONTROLLERİ
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: Row(

                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [

                              IconButton(
                                icon: const Icon(Icons.skip_previous, size: 40),
                                color: Colors.white,

                                onPressed:
                                (playbackState?.queueIndex ??
                                    0) == 0
                                    ?
                                null
                                    : audioHandler.skipToPrevious,
                              ),

                              IconButton(
                                icon: Icon(
                                  isPlaying

                                      ? Icons.pause_circle_filled
                                      : Icons.play_circle_filled,

                                  size: 80,
                                  color: Colors.white,
                                ),

                                onPressed: isLoading == true
                                    ? null
                                    : (isPlaying

                                    ? audioHandler.pause
                                    : audioHandler.play),
                              ),


                              IconButton(
                                icon: const Icon(Icons.skip_next, size: 40),

                                color: Colors.white,
                                onPressed: playbackState?.queueIndex ==
                                    (audioHandler.queue.value.length - 1)

                                    ?
                                null
                                    : audioHandler.skipToNext,
                              ),
                            ],

                          ),
                        ),

                        const SizedBox(height: 16),

                        // SES BUTONU

                        IconButton(
                          icon: Icon(
                            _volume == 0

                                ? Icons.volume_off
                                : _volume < 0.5
                                ? Icons.volume_down

                                : Icons.volume_up,
                            size: 32,
                            color: Colors.white,
                          ),

                          onPressed: () {
                            setState(() {
                              _showVolumeSlider = !_showVolumeSlider;

                            });
                          },
                        ),

                        const SizedBox(height: 20), // Reklam için boşluk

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
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildErrorWidget() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 40.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, color: Colors.orange, size: 48),
          SizedBox(height: 16),
          Text(
            'Radyo Çalınamıyor',
            style: TextStyle(color: Colors.white, fontSize: 18),
          ),
          SizedBox(height: 4),
          Text(
            'Bu istasyon çevrimdışı veya adres değiştirmiş olabilir.',
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildVisualizer(bool isPlaying) {
    if (_visualizationType == VisualizationType.none || !isPlaying) {
      return const SizedBox(height: 100);
    }

    if (_visualizationType == VisualizationType.spectrum) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20.0),
        child: SpectrumAnalyzer(
          frequencyData: null,
          barColor: Theme.of(context).colorScheme.secondary,
          barCount: 30,
        ),
      );
    }

    if (_visualizationType == VisualizationType.vuMeter) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20.0, horizontal: 32),
        child: VUMeter(amplitudeStream: null),
      );
    }

    return const SizedBox(height: 100);
  }


  Future<void> _toggleFavorite(RadioStation station, bool isFavorite) async {
    if (station.name == 'Yükleniyor...') return;
    if (isFavorite) {
      await _favoritesService.removeFavorite(station.stationuuid);
      _showMessage('Favorilerden çıkarıldı');
    } else {
      await _favoritesService.addFavorite(station);
      _showMessage('Favorilere eklendi');
    }
    setState(() {});
  }

  void _showMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Widget _buildDefaultIcon() {
    return Icon(
      Icons.radio,
      size: 80,
      color: Theme.of(context).colorScheme.secondary,
    );
  }

  void _showSleepTimerOptions(
      BuildContext context, RadioAudioHandler audioHandler) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).bottomSheetTheme.backgroundColor,
      builder: (context) {
        return Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.close),

              title: const Text('Zamanlayıcıyı Kapat'),
              onTap: () {
                audioHandler.setSleepTimer(null);
                Navigator.pop(context);
              },
            ),
            ListTile(

              leading: const Icon(Icons.timer_outlined),
              title: const Text('15 Dakika'),
              onTap: () {
                audioHandler.setSleepTimer(const Duration(minutes: 15));
                Navigator.pop(context);
              },
            ),

            ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: const Text('30 Dakika'),
              onTap: () {
                audioHandler.setSleepTimer(const Duration(minutes: 30));
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: const Text('60 Dakika'),
              onTap: () {
                audioHandler.setSleepTimer(const Duration(minutes: 60));

                Navigator.pop(context);
              },
            ),
          ],
        );
      },
    );
  }
}