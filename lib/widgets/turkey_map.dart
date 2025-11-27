import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'dart:math' as math;
import '../models/map_level.dart';

class TurkeyMapWidget extends StatefulWidget {
  final MapLevel currentLevel;
  final String? selectedRegion;
  final String? selectedProvince;
  final Function(String) onRegionTap;
  final Function(String) onProvinceTap;

  const TurkeyMapWidget({
    Key? key,
    required this.currentLevel,
    this.selectedRegion,
    this.selectedProvince,
    required this.onRegionTap,
    required this.onProvinceTap,
  }) : super(key: key);

  @override
  State<TurkeyMapWidget> createState() => _TurkeyMapWidgetState();
}

class _TurkeyMapWidgetState extends State<TurkeyMapWidget> {
  Map<String, dynamic>? _geoJsonData;
  bool _isLoading = true;
  String? _hoveredCity;
  List<Map<String, dynamic>> _cities = [];

  @override
  void initState() {
    super.initState();
    _loadGeoJSON();
  }

  Future<void> _loadGeoJSON() async {
    try {
      final String data =
      await rootBundle.loadString('assets/maps/tr-cities-utf8.json');
      final Map<String, dynamic> geoData = json.decode(data);

      setState(() {
        _geoJsonData = geoData;
        _cities = _extractCities(geoData);
        _isLoading = false;
      });

      print('✅ GeoJSON yüklendi: ${_cities.length} şehir');
    } catch (e) {
      print('❌ GeoJSON yükleme hatası: $e');
      setState(() => _isLoading = false);
    }
  }

  List<Map<String, dynamic>> _extractCities(Map<String, dynamic> geoData) {
    final List<Map<String, dynamic>> cities = [];
    final features = geoData['features'] as List? ?? [];

    for (var feature in features) {
      final properties = feature['properties'] as Map<String, dynamic>? ?? {};
      final geometry = feature['geometry'] as Map<String, dynamic>? ?? {};

      final cityName = properties['name']?.toString() ?? 'Bilinmeyen';
      final coordinates = geometry['coordinates'];

      final geometryType = geometry['type']?.toString() ?? '';

      if (coordinates != null && geometryType.isNotEmpty) {
        final bounds = _calculateCityBounds(coordinates);
        cities.add({
          'name': cityName,
          'coordinates': coordinates,
          'bounds': bounds,
          'type': geometryType,
        });
      }
    }

    return cities;
  }

  Map<String, double> _calculateCityBounds(dynamic coordinates) {
    double minLng = 180.0, maxLng = -180.0;
    double minLat = 90.0, maxLat = -90.0;

    try {
      _processCoordinates(coordinates, (lng, lat) {
        if (lng < minLng) minLng = lng;
        if (lng > maxLng) maxLng = lng;
        if (lat < minLat) minLat = lat;
        if (lat > maxLat) maxLat = lat;
      });
    } catch (e) {
      print('❌ Bounds hesaplama hatası: $e');
    }

    // Minimum bounds değerleri
    if (minLng == 180.0) minLng = 25.0;
    if (maxLng == -180.0) maxLng = 45.0;
    if (minLat == 90.0) minLat = 35.0;
    if (maxLat == -90.0) maxLat = 42.5;

    return {
      'minLng': minLng,
      'maxLng': maxLng,
      'minLat': minLat,
      'maxLat': maxLat,
    };
  }

  void _processCoordinates(dynamic coords, Function(double, double) processor) {
    if (coords is List) {
      for (var item in coords) {
        if (item is List) {
          if (item.isNotEmpty) {
            if (item[0] is num) {
              // [lng, lat] formatı
              final lng = item[0].toDouble();
              final lat = item[1].toDouble();
              processor(lng, lat);
            } else {
              // İç içe liste - recursive olarak işle
              _processCoordinates(item, processor);
            }
          }
        }
      }
    }
  }

  // **** GÜNCELLEME (ANINDA NAVİGASYON) ****
  void _handleMapTap(Offset localPosition, Size containerSize) {
    if (_cities.isEmpty) return;

    for (var city in _cities.reversed) {
      final cityName = city['name']?.toString() ?? '';
      final bounds = city['bounds'] as Map<String, double>;

      // Tıklama tespiti (Bounds check)
      if (_isPointInCity(localPosition, containerSize, bounds)) {

        // Diyalog penceresi (showDialog) kaldırıldı.
        // Tıklandığı anda doğrudan il listesini açan fonksiyonu çağır:
        widget.onProvinceTap(cityName);
        return;
      }
    }
  }

  // Bu fonksiyon (_showCityPopup) artık kullanılmadığı için SİLİNDİ.

  bool _isPointInCity(
      Offset point, Size containerSize, Map<String, double> bounds) {
    const double turkeyMinLng = 25.0;
    const double turkeyMaxLng = 45.0;
    const double turkeyMinLat = 35.0;
    const double turkeyMaxLat = 42.5;

    final minLng = bounds['minLng'] ?? turkeyMinLng;
    final maxLng = bounds['maxLng'] ?? turkeyMaxLng;
    final minLat = bounds['minLat'] ?? turkeyMinLat;
    final maxLat = bounds['maxLat'] ?? turkeyMaxLat;

    final minX =
        ((minLng - turkeyMinLng) / (turkeyMaxLng - turkeyMinLng)) * containerSize.width;
    final maxX =
        ((maxLng - turkeyMinLng) / (turkeyMaxLng - turkeyMinLng)) * containerSize.width;

    final minY = containerSize.height - ((minLat - turkeyMinLat) / (turkeyMaxLat - turkeyMinLat)) * containerSize.height;
    final maxY = containerSize.height - ((maxLat - turkeyMinLat) / (turkeyMaxLat - turkeyMinLat)) * containerSize.height;

    // Düzeltilmiş Y ekseni kontrolü
    return point.dx >= minX - 10 &&
        point.dx <= maxX + 10 &&
        point.dy >= maxY - 10 &&
        point.dy <= minY + 10;
  }

  Color _getCityColor(String cityName) {
    if (widget.currentLevel == MapLevel.region &&
        widget.selectedRegion == cityName) {
      return Colors.red.withOpacity(0.7);
    } else if (widget.currentLevel == MapLevel.province &&
        widget.selectedProvince == cityName) {
      return Colors.green.withOpacity(0.7);
    } else if (_hoveredCity == cityName) {
      return Colors.blue.withOpacity(0.5);
    } else {
      // Koyu tema için harita rengi
      return Colors.blue.withOpacity(0.3);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Koyu tema için harita arka plan rengi
    final mapBackgroundColor = Theme.of(context).brightness == Brightness.dark
        ? Colors.grey.shade900
        : Colors.blue.shade50;

    return _isLoading
        ? const Center(child: CircularProgressIndicator())
        : _cities.isEmpty
        ? const Center(child: Text('Harita yüklenemedi'))
        : Stack(
      children: [
        Container(
          width: double.infinity,
          height: double.infinity,
          color: mapBackgroundColor, // Koyu temaya uygun
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: 800,
              height: 800,
              child: GestureDetector(
                onTapDown: (details) {
                  _handleMapTap(
                      details.localPosition, const Size(800, 800));
                },
                child: MouseRegion(
                  onHover: (event) {
                    for (var city in _cities.reversed) {
                      final cityName = city['name']?.toString() ?? '';
                      final bounds =
                      city['bounds'] as Map<String, double>;
                      if (_isPointInCity(event.localPosition,
                          const Size(800, 800), bounds)) {
                        setState(() => _hoveredCity = cityName);
                        return;
                      }
                    }
                    setState(() => _hoveredCity = null);
                  },
                  child: CustomPaint(
                    painter: TurkeyMapPainter(
                      cities: _cities,
                      currentLevel: widget.currentLevel,
                      selectedRegion: widget.selectedRegion,
                      selectedProvince: widget.selectedProvince,
                      getCityColor: _getCityColor,
                      hoveredCity: _hoveredCity,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 100, // AppBar'ın altına indi (Glassmorphism yüzünden)
          left: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor.withOpacity(0.8),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              '${_cities.length} İl - Tıklayarak Seçin',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.blueAccent,
              ),
            ),
          ),
        ),
        if (_hoveredCity != null)
          Positioned(
            bottom: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color?.withOpacity(0.9),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.location_on,
                      color: Colors.blue, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    _hoveredCity!,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class TurkeyMapPainter extends CustomPainter {
  final List<Map<String, dynamic>> cities;
  final MapLevel currentLevel;
  final String? selectedRegion;
  final String? selectedProvince;
  final Color Function(String) getCityColor;
  final String? hoveredCity;

  TurkeyMapPainter({
    required this.cities,
    required this.currentLevel,
    this.selectedRegion,
    this.selectedProvince,
    required this.getCityColor,
    this.hoveredCity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (var city in cities) {
      final cityName = city['name']?.toString() ?? '';
      final coordinates = city['coordinates'];

      final geometryType = city['type']?.toString() ?? '';

      final color = getCityColor(cityName);

      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;

      final borderPaint = Paint()
        ..color = Colors.white.withOpacity(0.5) // Koyu temada daha iyi
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5;

      try {
        _drawCity(canvas, size, coordinates, geometryType, paint, borderPaint);
      } catch (e) {
        print('❌ Şehir çizilemedi ($cityName): $e');
      }
    }
  }

  void _drawCity(Canvas canvas, Size size, dynamic coordinates,
      String geometryType, Paint fillPaint, Paint borderPaint) {

    final List<dynamic> coordsList = coordinates as List;

    if (geometryType == 'Polygon') {
      _drawPolygon(canvas, size, coordsList, fillPaint, borderPaint);

    } else if (geometryType == 'MultiPolygon') {
      for (var polygon in coordsList) {
        if (polygon is List) {
          _drawPolygon(canvas, size, polygon, fillPaint, borderPaint);
        }
      }
    }
  }

  void _drawPolygon(Canvas canvas, Size size, List<dynamic> polygonCoords,
      Paint fillPaint, Paint borderPaint) {
    for (var ring in polygonCoords) {
      if (ring is List && ring.isNotEmpty) {
        _drawSinglePolygon(canvas, size, ring, fillPaint, borderPaint);
      }
    }
  }

  void _drawSinglePolygon(Canvas canvas, Size size, List<dynamic> ring,
      Paint fillPaint, Paint borderPaint) {
    final path = Path();
    bool firstPoint = true;
    int pointCount = 0;

    for (var coord in ring) {
      if (coord is List &&
          coord.length >= 2 &&
          coord[0] is num &&
          coord[1] is num) {
        final lng = coord[0].toDouble();
        final lat = coord[1].toDouble();

        final x = ((lng - 25.0) / (45.0 - 25.0)) * size.width;
        final y = size.height - ((lat - 35.0) / (42.5 - 35.0)) * size.height;

        if (firstPoint) {
          path.moveTo(x, y);
          firstPoint = false;
        } else {
          path.lineTo(x, y);
        }
        pointCount++;
      }
    }

    if (pointCount > 2) {
      path.close();
      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, borderPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}