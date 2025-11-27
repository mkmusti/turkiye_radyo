// DOSYA: .\lib\screens\map_screen.dart

import 'dart:ui';

import 'package:audio_service/audio_service.dart'; // Yeri değişti (üstte)
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:turkiye_radyo/screens/help_screen.dart';
import 'package:turkiye_radyo/services/audio_player_service.dart';
import 'package:turkiye_radyo/services/radio_api_service.dart';
import 'package:turkiye_radyo/services/recently_played_service.dart';
import '../models/radio_station.dart';
import '../widgets/turkey_map.dart';
import '../services/favorites_service.dart';
import '../models/map_level.dart';
import 'radio_list_screen.dart';
import 'player_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({Key? key}) : super(key: key);
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen>
    with SingleTickerProviderStateMixin {
  MapLevel _currentLevel = MapLevel.country;
  String? _selectedRegion;
  String? _selectedProvince;

  late AnimationController _animationController;
  final FavoritesService _favoritesService = FavoritesService();
  final RecentlyPlayedService _recentService = RecentlyPlayedService();
  List<RadioStation> _favorites = [];
  List<RadioStation> _recentlyPlayed = [];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _loadFavorites();
    _loadRecentlyPlayed();
  }

  Future<void> _loadFavorites() async {
    final favorites = await _favoritesService.loadFavorites();
    if(mounted) setState(() => _favorites = favorites);
  }

  Future<void> _loadRecentlyPlayed() async {
    final recent = await _recentService.loadRecent();
    if(mounted) setState(() => _recentlyPlayed = recent);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _handleRegionTap(String region) {
    print('🗺️ Bölge seçildi: $region');
    if (region.isEmpty) {
      setState(() {
        _currentLevel = MapLevel.country;
        _selectedRegion = null;
        _selectedProvince = null;
      });
    } else {
      setState(() {
        _currentLevel = MapLevel.region;
        _selectedRegion = region;
        _selectedProvince = null;
      });
      _animationController.forward(from: 0);
    }
  }

  void _handleProvinceTap(String province) {
    print('🏙️ İl seçildi: $province');
    setState(() {
      _selectedProvince = province;
      _currentLevel = MapLevel.province;
    });
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RadioListScreen(
          province: province,
          region: _selectedRegion,
        ),
      ),
    ).then((_) {
      _loadFavorites();
      _loadRecentlyPlayed();
    });
  }

  void _playStationFromList(RadioStation station, List<RadioStation> list) {
    final audioHandler = Provider.of<RadioAudioHandler>(context, listen: false);
    final queue = list.map((s) => s.toMediaItem()).toList();
    final index = list.indexWhere((s) => s.stationuuid == station.stationuuid);
    if (index >= 0) {
      audioHandler.playQueue(queue, index);
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const PlayerScreen()),
      ).then((_) {
        _loadFavorites();
        _loadRecentlyPlayed();
      });
    }
  }

  void _showFavorites() {
    _loadFavorites();
    _showRadioListSheet(
      context: context,
      title: 'Favori Radyolarım',
      icon: Icons.favorite,
      iconColor: Colors.red,
      stations: _favorites,
      onEmptyMessage: 'Henüz favori radyo eklemediniz',
      onEmptyButtonText: 'Radyoları Keşfet',
    );
  }

  void _showRecentlyPlayed() {
    _loadRecentlyPlayed();
    _showRadioListSheet(
      context: context,
      title: 'Son Dinlenenler',
      icon: Icons.history,
      iconColor: Colors.blueAccent, // Bu renk kalabilir (veya tema rengi)
      stations: _recentlyPlayed,
      onEmptyMessage: 'Henüz radyo dinlemediniz',
      onEmptyButtonText: 'Haritadan Seç',
    );
  }

  void _showRadioListSheet({
    required BuildContext context,
    required String title,
    required IconData icon,
    required Color iconColor,
    required List<RadioStation> stations,
    required String onEmptyMessage,
    required String onEmptyButtonText,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize:
        0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          decoration: BoxDecoration(
            // Ana temadan al
            color: Theme.of(context).bottomSheetTheme.backgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [

              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color:
                  Colors.grey.shade700,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(

                  children: [
                    Icon(icon, color: iconColor),
                    const SizedBox(width: 8),
                    Text(

                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),

                    ),
                    const Spacer(),
                    Text(
                      '${stations.length}',

                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.grey.shade400,
                      ),
                    ),

                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: stations.isEmpty

                    ?
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.radio_outlined,

                          size: 64, color: Colors.grey.shade800),
                      const SizedBox(height: 16),
                      Text(
                        onEmptyMessage,

                        style: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 16,
                        ),

                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () {

                          Navigator.pop(context);
                          if (onEmptyButtonText == 'Radyoları Keşfet') {
                            Navigator.push(
                              context,

                              MaterialPageRoute(
                                builder: (context) => const RadioListScreen(
                                  province: '',

                                  region: 'Tüm Türkiye',
                                ),
                              ),

                            );
                          }
                        },
                        icon: const Icon(Icons.explore),
                        label: Text(onEmptyButtonText),
                      ),

                    ],
                  ),
                )
                    : ListView.builder(
                  controller: scrollController,

                  itemCount: stations.length,
                  itemBuilder: (context, index) {
                    final station = stations[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(

                          horizontal: 16, vertical: 4),
                      child: ListTile(
                        leading: CircleAvatar(

                          backgroundColor: Theme.of(context).primaryColor.withOpacity(0.5),
                          child: station.favicon.isNotEmpty
                              ? Image.network(
                            station.favicon,

                            errorBuilder: (_, __, ___) =>
                                Icon(Icons.radio,
                                    color: Theme.of(context).colorScheme.secondary),

                          )
                              :  Icon(Icons.radio,
                              color: Theme.of(context).colorScheme.secondary),
                        ),

                        title: Text(
                          station.name,
                          style: const TextStyle(

                              fontWeight: FontWeight.w600),
                        ),
                        subtitle: station.state.isNotEmpty
                            ?
                        Text('📍 ${station.state}')
                            : null,
                        trailing:  Icon(
                          Icons.play_circle_filled,

                          color: Theme.of(context).colorScheme.secondary,
                          size: 32,
                        ),
                        onTap: () {

                          Navigator.pop(context);
                          _playStationFromList(station, stations);
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  // **** YENİ: MİNİ OYNATICI WIDGET'I ****
  Widget _buildMiniPlayer(RadioAudioHandler audioHandler) {
    // Hem son hafızadaki istasyonu hem de o an çalınan istasyonu dinle
    return StreamBuilder<MediaItem?>(
      stream: audioHandler.lastPlayedMediaItem,
      builder: (context, lastPlayedSnapshot) {
        // O an çalınan bir radyo varsa onu (PlayerScreen'den geleni) kullan
        final currentMediaItem = audioHandler.mediaItem.value;
        // O an çalınan yoksa hafızadaki son radyoyu kullan
        final mediaItem = currentMediaItem ?? lastPlayedSnapshot.data;

        if (mediaItem == null) {
          // Gösterilecek radyo yoksa boş widget
          return const SizedBox.shrink();
        }

        // Mini oynatıcı, oynatma durumunu (play/pause) da bilmeli
        return StreamBuilder<PlaybackState>(
          stream: audioHandler.playbackState,
          builder: (context, playbackSnapshot) {
            final playbackState = playbackSnapshot.data;
            final isPlaying = playbackState?.playing ?? false;
            final isLoading = playbackState?.processingState ==
                AudioProcessingState.loading ||
                playbackState?.processingState ==
                    AudioProcessingState.buffering;

            // Alttaki "Tüm Radyolar" butonu ile çakışmasın
            final bottomPadding = _currentLevel == MapLevel.country ? 70.0 : 0.0;

            return Positioned(
              bottom: 16.0 + bottomPadding,
              left: 16,
              right: 16,
              child: GestureDetector(
                onTap: () {
                  // Tıklanınca büyük oynatıcı ekranını aç
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const PlayerScreen()),
                  ).then((_) {
                    _loadFavorites();
                    _loadRecentlyPlayed();
                  });
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white.withOpacity(0.2)),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Theme.of(context).primaryColor,
                          child: mediaItem.artUri != null
                              ? Image.network(mediaItem.artUri.toString())
                              : Icon(Icons.radio, color: Theme.of(context).colorScheme.secondary),
                        ),
                        title: Text(
                          mediaItem.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          mediaItem.artist ?? 'Canlı Yayın',
                          maxLines: 1,
                        ),
                        trailing: isLoading
                            ? const CircularProgressIndicator()
                            : IconButton(
                          icon: Icon(
                            isPlaying
                                ? Icons.pause_circle_filled
                                : Icons.play_circle_filled,
                            size: 36,
                            color: Theme.of(context).colorScheme.secondary,
                          ),
                          onPressed: () {
                            if (isPlaying) {
                              audioHandler.pause();
                            } else {
                              audioHandler.play();
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }


  @override
  Widget build(BuildContext context) {
    final audioHandler = context.watch<RadioAudioHandler?>();
// Audio handler yoksa hata göster
    if (audioHandler == null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [

                const Icon(Icons.error_outline, size: 64, color: Colors.orange),
                const SizedBox(height: 16),
                const Text(
                  'Ses Servisi Hazır Değil',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),

                ),
                const SizedBox(height: 8),
                const Text(
                  'Radyo çalma özelliği şu anda kullanılamıyor.\nUygulamayı kapatıp tekrar açmayı deneyin.',
                  textAlign: TextAlign.center,

                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {

                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (context) => const MapScreen()),
                    );
                  },
                  child: const Text('Tekrar Dene'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Harita
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: TurkeyMapWidget(
              key: ValueKey('$_currentLevel-$_selectedRegion-$_selectedProvince'),

              currentLevel: _currentLevel,
              selectedRegion: _selectedRegion,
              selectedProvince: _selectedProvince,
              onRegionTap: _handleRegionTap,
              onProvinceTap: _handleProvinceTap,
            ),
          ),

          //
          //Glassmorphism AppBar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),

                child: Container(
                  // Camsı temaya uygun
                  color: Theme.of(context).appBarTheme.backgroundColor!,
                  child: AppBar(
                    backgroundColor: Colors.transparent,
                    title: const Text('🇹🇷 Türkiye Radyoları', style:
                    TextStyle(color: Colors.white)),
                    elevation: 0,
                    actions: [
                      IconButton(
                        icon: Badge(

                          label: Text('${_recentlyPlayed.length}'),
                          isLabelVisible: _recentlyPlayed.isNotEmpty,
                          child: const Icon(Icons.history),
                        ),

                        color: Colors.white,
                        onPressed: _showRecentlyPlayed,
                        tooltip: 'Son Dinlenenler',
                      ),

                      IconButton(
                        icon: Badge(
                          label: Text('${_favorites.length}'),
                          isLabelVisible: _favorites.isNotEmpty,

                          child: const Icon(Icons.favorite),
                        ),
                        color: Colors.white,
                        onPressed: _showFavorites,

                        tooltip: 'Favorilerim',
                      ),
                      IconButton(
                        icon: const Icon(Icons.help_outline),

                        color: Colors.white,
                        onPressed: () {
                          Navigator.push(
                            context,

                            MaterialPageRoute(builder: (context) => const HelpScreen()),
                          );
                        },
                        tooltip: 'Yardım ve Destek',
                      ),
                    ],
                  ),

                ),
              ),
            ),
          ),

          // **** YENİ: MİNİ OYNATICI ****
          _buildMiniPlayer(audioHandler),

        ],
      ),
      bottomNavigationBar: _currentLevel != MapLevel.country
          ?
      BottomAppBar(
        // Camsı tema (main.dart'tan alır)
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton.icon(
                onPressed: () {

                  if (_currentLevel == MapLevel.region) {
                    _handleRegionTap('');
                  } else if (_currentLevel == MapLevel.province) {
                    setState(() {

                      _currentLevel = MapLevel.region;
                      _selectedProvince = null;
                    });
                  }
                },
                icon: const Icon(Icons.arrow_back),

                label: Text(
                  _currentLevel == MapLevel.region
                      ? 'Türkiye Haritası'
                      : 'Bölge Haritası',
                ),

              ),
            ],
          ),
        ),
      )
          : null,
      floatingActionButton: _currentLevel == MapLevel.country
          ?
      FloatingActionButton.extended(
        heroTag: null,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const RadioListScreen(
                province: '',

                region: 'Tüm Türkiye',
              ),
            ),
          ).then((_) {
            _loadFavorites();
            _loadRecentlyPlayed();
          });
        },
        icon: const Icon(Icons.list),

        label: const Text('Tüm Radyolar'),
        // Renk temadan alındı (main.dart)
      )
          : null,
    );
  }
}