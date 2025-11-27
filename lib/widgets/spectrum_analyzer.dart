import 'package:flutter/material.dart';
import 'dart:math' as math;

class SpectrumAnalyzer extends StatefulWidget {
  final List<double>? frequencyData;
  final Color barColor;
  final int barCount;

  const SpectrumAnalyzer({
    Key? key,
    this.frequencyData,
    this.barColor = Colors.blue,
    this.barCount = 20,
  }) : super(key: key);

  @override
  State<SpectrumAnalyzer> createState() => _SpectrumAnalyzerState();
}

class _SpectrumAnalyzerState extends State<SpectrumAnalyzer> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  List<double> _barHeights = [];
  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();
    _barHeights = List.generate(widget.barCount, (_) => 0.1);

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );

    // Demo animasyon
    if (widget.frequencyData == null) {
      _startDemoAnimation();
    }
  }

  void _startDemoAnimation() {
    _animationController.repeat();
    _animationController.addListener(() {
      setState(() {
        for (int i = 0; i < _barHeights.length; i++) {
          // Her bar için farklı frekans simülasyonu
          double target = _random.nextDouble();

          // Düşük frekanslarda daha yüksek değerler
          if (i < _barHeights.length * 0.3) {
            target = 0.4 + (_random.nextDouble() * 0.6);
          }

          // Yumuşak geçiş
          _barHeights[i] = _barHeights[i] * 0.7 + target * 0.3;
        }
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
      size: const Size(double.infinity, 120),
      painter: _SpectrumPainter(
        barHeights: widget.frequencyData ?? _barHeights,
        barColor: widget.barColor,
      ),
    );
  }
}

class _SpectrumPainter extends CustomPainter {
  final List<double> barHeights;
  final Color barColor;

  _SpectrumPainter({
    required this.barHeights,
    required this.barColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (barHeights.isEmpty) return;

    final int barCount = barHeights.length;
    final double barWidth = (size.width - (barCount - 1) * 2) / barCount;
    final double maxHeight = size.height;

    for (int i = 0; i < barCount; i++) {
      final double height = (barHeights[i].clamp(0.0, 1.0) * maxHeight);
      final double left = i * (barWidth + 2);
      final double top = maxHeight - height;

      // Gradient renk: mavi -> cyan -> yeşil
      final gradient = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          barColor,
          barColor.withOpacity(0.6),
          barColor.withOpacity(0.3),
        ],
      );

      final rect = Rect.fromLTWH(left, top, barWidth, height);
      final paint = Paint()
        ..shader = gradient.createShader(rect)
        ..style = PaintingStyle.fill;

      final rrect = RRect.fromRectAndRadius(
        rect,
        const Radius.circular(2),
      );

      canvas.drawRRect(rrect, paint);

      // Yansıma efekti (mirror)
      final mirrorRect = Rect.fromLTWH(
        left,
        maxHeight,
        barWidth,
        height * 0.3,
      );
      final mirrorPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            barColor.withOpacity(0.2),
            Colors.transparent,
          ],
        ).createShader(mirrorRect);

      canvas.drawRRect(
        RRect.fromRectAndRadius(mirrorRect, const Radius.circular(2)),
        mirrorPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_SpectrumPainter oldDelegate) {
    return true;
  }
}
