import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import 'login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final _pageCtrl = PageController();
  late final AnimationController _pulseCtrl;
  int _page = 0;

  static const _slides = [
    _OnboardingSlide(
      prefix: '',
      highlight: 'Beginner Friendly',
      suffix: '',
      kind: _ArtworkKind.candlestickWave,
    ),
    _OnboardingSlide(
      prefix: 'From ',
      highlight: 'Stocks, Crypto,\nUS Treasury & Commodity',
      suffix: '',
      kind: _ArtworkKind.assetHub,
    ),
    _OnboardingSlide(
      prefix: 'Open Your eyes with\n',
      highlight: 'Micro & Macro view',
      suffix: '',
      kind: _ArtworkKind.orbitalPrism,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _pageCtrl.dispose();
    super.dispose();
  }

  void _goToLogin() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  void _next() {
    if (_page < _slides.length - 1) {
      _pageCtrl.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    } else {
      _goToLogin();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _page == _slides.length - 1;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            children: [
              // Main Swipeable Slides
              Expanded(
                child: PageView.builder(
                  controller: _pageCtrl,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (_, idx) {
                    final slide = _slides[idx];
                    return Column(
                      children: [
                        Expanded(
                          child: AnimatedBuilder(
                            animation: _pulseCtrl,
                            builder: (_, _) => CustomPaint(
                              painter: _OnboardingArtworkPainter(
                                kind: slide.kind,
                                t: _pulseCtrl.value,
                              ),
                              child: const SizedBox.expand(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Dash Indicator
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(_slides.length, (i) {
                            final active = i == _page;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              width: active ? 22 : 14,
                              height: 3,
                              decoration: BoxDecoration(
                                color: active
                                    ? AppColors.primaryHover
                                    : AppColors.borderStrong,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 24),
                        // Headline
                        RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: AppTheme.headline().copyWith(
                              fontSize: 24,
                              height: 1.32,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                            children: [
                              if (slide.prefix.isNotEmpty)
                                TextSpan(text: slide.prefix),
                              TextSpan(
                                text: slide.highlight,
                                style: const TextStyle(
                                  color: AppColors.primaryHover,
                                ),
                              ),
                              if (slide.suffix.isNotEmpty)
                                TextSpan(text: slide.suffix),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    );
                  },
                ),
              ),

              // Skip Button
              TextButton(
                onPressed: _goToLogin,
                child: Text(
                  'Skip',
                  style: AppTheme.bodySmall(AppColors.textSecondary)
                      .copyWith(fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(height: 8),

              // Primary Pill Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _next,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.textPrimary,
                    elevation: 0,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    isLast ? 'Get Started' : 'Next',
                    style: AppTheme.subhead(AppColors.textPrimary).copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _ArtworkKind { candlestickWave, assetHub, orbitalPrism }

class _OnboardingSlide {
  final String prefix;
  final String highlight;
  final String suffix;
  final _ArtworkKind kind;

  const _OnboardingSlide({
    required this.prefix,
    required this.highlight,
    required this.suffix,
    required this.kind,
  });
}

class _OnboardingArtworkPainter extends CustomPainter {
  final _ArtworkKind kind;
  final double t;

  const _OnboardingArtworkPainter({required this.kind, required this.t});

  static const _blueBright = Color(0xFF93C5FD);
  static const _blueMid = Color(0xFF60A5FA);
  static const _blueDeep = Color(0xFF1E3A8A);
  static const _blueSurface = Color(0xFF0B1528);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Subtle ambient blue glow behind artwork
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.primaryHover.withValues(alpha: 0.25 + 0.06 * t),
          AppColors.primary.withValues(alpha: 0.08),
          Colors.transparent,
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(
        Rect.fromCircle(
          center: center,
          radius: math.min(size.width, size.height) * 0.48,
        ),
      );
    canvas.drawCircle(
      center,
      math.min(size.width, size.height) * 0.48,
      glowPaint,
    );

    switch (kind) {
      case _ArtworkKind.candlestickWave:
        _paintCandlestickWave(canvas, size, center);
      case _ArtworkKind.assetHub:
        _paintAssetHub(canvas, size, center);
      case _ArtworkKind.orbitalPrism:
        _paintOrbitalPrism(canvas, size, center);
    }
  }

  void _paintCandlestickWave(Canvas canvas, Size size, Offset center) {
    final w = size.width;
    final h = size.height;

    // Dotted wave mesh
    final dotPaint = Paint()..style = PaintingStyle.fill;
    const cols = 28;
    const rows = 10;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final nx = c / (cols - 1);
        final x = w * 0.08 + nx * w * 0.84;
        final wave = math.sin(nx * math.pi * 2.2 + t * 1.4 + r * 0.35) * 26;
        final y = center.dy - 20 + (r - rows / 2) * 12 + wave;
        final alpha = (0.12 + 0.55 * math.sin(nx * math.pi)).clamp(0.05, 0.7);
        dotPaint.color = AppColors.primaryHover.withValues(alpha: alpha);
        canvas.drawCircle(Offset(x, y), 1.7, dotPaint);
      }
    }

    // Glowing candlesticks
    final candles = [
      (0.20, 0.46, 0.58, 0.40, 0.63),
      (0.32, 0.40, 0.53, 0.34, 0.58),
      (0.44, 0.44, 0.56, 0.38, 0.61),
      (0.56, 0.34, 0.48, 0.28, 0.53),
      (0.68, 0.38, 0.50, 0.32, 0.56),
      (0.80, 0.30, 0.44, 0.25, 0.49),
    ];

    final wickPaint = Paint()
      ..color = _blueMid.withValues(alpha: 0.75)
      ..strokeWidth = 2;

    for (final c in candles) {
      final x = w * c.$1;
      final top = h * c.$2;
      final bottom = h * c.$3;
      final wickTop = h * c.$4;
      final wickBottom = h * c.$5;
      canvas.drawLine(Offset(x, wickTop), Offset(x, wickBottom), wickPaint);
      final bodyPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _blueBright,
            AppColors.primary.withValues(alpha: 0.85),
          ],
        ).createShader(Rect.fromLTRB(x - 8, top, x + 8, bottom));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(x - 7, top, x + 7, bottom),
          const Radius.circular(3),
        ),
        bodyPaint,
      );
    }
  }

  void _paintAssetHub(Canvas canvas, Size size, Offset center) {
    final radius = math.min(size.width, size.height) * 0.26;

    // Circuit traces
    final tracePaint = Paint()
      ..color = AppColors.borderStrong
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;

    for (var i = 0; i < 6; i++) {
      final angle = (i * math.pi / 3) + 0.3;
      final start = Offset(
        center.dx + math.cos(angle) * (radius * 0.9),
        center.dy + 20 + math.sin(angle) * (radius * 0.55),
      );
      final end = Offset(
        center.dx + math.cos(angle) * (radius * 1.45),
        center.dy + 28 + math.sin(angle) * (radius * 0.9),
      );
      canvas.drawLine(start, end, tracePaint);
      canvas.drawCircle(
        end,
        3,
        Paint()..color = AppColors.primaryHover.withValues(alpha: 0.75),
      );
    }

    // Lower & upper futuristic disc rings
    final baseRect = Rect.fromCenter(
      center: Offset(center.dx, center.dy + 22),
      width: radius * 2.1,
      height: radius * 0.95,
    );
    canvas.drawOval(
      baseRect,
      Paint()
        ..color = const Color(0xFF0F172A)
        ..style = PaintingStyle.fill,
    );
    canvas.drawOval(
      baseRect,
      Paint()
        ..color = AppColors.primaryHover.withValues(alpha: 0.55)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );

    final topRect = Rect.fromCenter(
      center: Offset(center.dx, center.dy - 8 - t * 6),
      width: radius * 1.65,
      height: radius * 0.72,
    );
    canvas.drawOval(
      topRect,
      Paint()
        ..color = _blueSurface
        ..style = PaintingStyle.fill,
    );
    canvas.drawOval(
      topRect,
      Paint()
        ..color = _blueBright
        ..strokeWidth = 2.4
        ..style = PaintingStyle.stroke,
    );

    // 4 Asset Badges orbiting above hub
    final badges = [
      (Offset(center.dx - radius * 0.75, center.dy - radius * 0.65), Icons.show_chart_rounded),
      (Offset(center.dx + radius * 0.75, center.dy - radius * 0.65), Icons.currency_bitcoin_rounded),
      (Offset(center.dx - radius * 0.5, center.dy - radius * 1.05), Icons.account_balance_rounded),
      (Offset(center.dx + radius * 0.5, center.dy - radius * 1.05), Icons.diamond_rounded),
    ];

    for (final b in badges) {
      final pos = Offset(b.$1.dx, b.$1.dy - t * 5);
      canvas.drawCircle(
        pos,
        17,
        Paint()..color = const Color(0xFF111827),
      );
      canvas.drawCircle(
        pos,
        17,
        Paint()
          ..color = AppColors.primaryHover.withValues(alpha: 0.75)
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(b.$2.codePoint),
          style: TextStyle(
            fontSize: 17,
            fontFamily: b.$2.fontFamily,
            color: _blueBright,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
    }
  }

  void _paintOrbitalPrism(Canvas canvas, Size size, Offset center) {
    final r = math.min(size.width, size.height) * 0.24;

    // Outer tilted orbital ring
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.35 + t * 0.08);
    final ringRect = Rect.fromCenter(
      center: Offset.zero,
      width: r * 2.5,
      height: r * 0.85,
    );
    canvas.drawOval(
      ringRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [_blueBright, AppColors.primary, _blueMid],
        ).createShader(ringRect)
        ..strokeWidth = 12
        ..style = PaintingStyle.stroke,
    );
    canvas.restore();

    // Central faceted diamond (Micro & Macro lens)
    final diamond = Path()
      ..moveTo(center.dx, center.dy - r * 0.95)
      ..lineTo(center.dx + r * 0.78, center.dy)
      ..lineTo(center.dx, center.dy + r * 0.95)
      ..lineTo(center.dx - r * 0.78, center.dy)
      ..close();

    canvas.drawPath(
      diamond,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _blueBright,
            AppColors.primary,
            _blueDeep,
          ],
        ).createShader(
          Rect.fromCenter(center: center, width: r * 1.6, height: r * 1.9),
        ),
    );

    // Inner eye / core circle
    canvas.drawCircle(
      center,
      r * 0.26,
      Paint()..color = _blueSurface.withValues(alpha: 0.85),
    );
    canvas.drawCircle(
      center,
      r * 0.14,
      Paint()..color = _blueBright,
    );

    // Floating mini shards
    final shards = [
      Offset(center.dx - r * 1.15, center.dy - r * 0.65),
      Offset(center.dx + r * 1.15, center.dy - r * 0.45),
      Offset(center.dx - r * 0.85, center.dy + r * 0.85),
    ];
    for (final s in shards) {
      final p = Offset(s.dx, s.dy + (t - 0.5) * 10);
      final mini = Path()
        ..moveTo(p.dx, p.dy - 11)
        ..lineTo(p.dx + 9, p.dy)
        ..lineTo(p.dx, p.dy + 11)
        ..lineTo(p.dx - 9, p.dy)
        ..close();
      canvas.drawPath(mini, Paint()..color = _blueMid);
    }
  }

  @override
  bool shouldRepaint(covariant _OnboardingArtworkPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.t != t;
}
