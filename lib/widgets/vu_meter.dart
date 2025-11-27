import 'package:flutter/material.dart';
import 'dart:math' as math;

class VUMeter extends StatefulWidget {
  final Stream<double>? amplitudeStream;
  final Color activeColor;
  final Color inactiveColor;

  const VUMeter({
    Key? key,
    this.amplitudeStream,
    this.activeColor = Colors.green,
    this.inactiveColor = Colors.grey,
  }) : super(key: key);

  @override
  State<VUMeter> createState() => _VUMeterState();
}

class _VUMeterState extends State<VUMeter> with SingleTickerProviderStateMixin {
  double _currentLevel = 0.0;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );

    // Eğer stream yoksa rastgele animasyon yap (demo)
    if (widget.amplitudeStream == null) {
      _startDemoAnimation();
    } else {
      widget.amplitudeStream!.listen((amplitude) {
        setState(() {
          _currentLevel = amplitude.clamp(0.0, 1.0);
        });
      });
    }
  }

  void _startDemoAnimation() {
    _animationController.repeat(reverse: true);
    _animationController.addListener(() {
      setState(() {
        // Rastgele seviye üret
        _currentLevel = 0.3 + (math.Random().nextDouble() * 0.7);
      });
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(double.infinity, 80),
      painter: _VUMeterPainter(
        level: _currentLevel,
        activeColor: widget.activeColor,
        inactiveColor: widget.inactiveColor,
      ),
    );
  }
}

class _VUMeterPainter extends CustomPainter {
  final double level;
  final Color activeColor;
  final Color inactiveColor;

  _VUMeterPainter({
    required this.level,
    required this.activeColor,
    required this.inactiveColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const int barCount = 20;
    final double barWidth = (size.width - (barCount - 1) * 4) / barCount;
    final int activeBarCount = (barCount * level).round();

    for (int i = 0; i < barCount; i++) {
      final bool isActive = i < activeBarCount;
      final double left = i * (barWidth + 4);

      // Renk geçişi: yeşil -> sarı -> kırmızı
      Color barColor;
      if (!isActive) {
        barColor = inactiveColor.withOpacity(0.3);
      } else if (i < barCount * 0.6) {
        barColor = Colors.green;
      } else if (i < barCount * 0.85) {
        barColor = Colors.yellow;
      } else {
        barColor = Colors.red;
      }

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, 0, barWidth, size.height),
        const Radius.circular(4),
      );

      final paint = Paint()
        ..color = barColor
        ..style = PaintingStyle.fill;

      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(_VUMeterPainter oldDelegate) {
    return oldDelegate.level != level;
  }
}
