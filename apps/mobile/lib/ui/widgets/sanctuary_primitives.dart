import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Tier 1 Alive Open-Canvas primitive: soft top-bleed atmospheric sky or domain
/// gradient fading seamlessly to transparent over the scaffold canvas
/// (`#F7F5F0` Light / `#161615` Dark) around 40–45% of screen height.
/// Never wraps content in a rectangular box border.
class AtmosphericSkyWash extends StatelessWidget {
  final Color lightTintColor;
  final double lightTopAlpha;
  final Color darkTintColor;
  final double darkTopAlpha;
  final double? height;

  const AtmosphericSkyWash({
    super.key,
    required this.lightTintColor,
    this.lightTopAlpha = 0.12,
    required this.darkTintColor,
    this.darkTopAlpha = 0.16,
    this.height,
  });

  static Color _resolveDarkAccent(Color lightTint) {
    if (lightTint == AppColors.roo || lightTint == AppColors.rooCrimson) {
      return AppColors.rooLight;
    }
    if (lightTint == AppColors.scout) return AppColors.scoutLight;
    if (lightTint == AppColors.seren) return AppColors.serenLight;
    if (lightTint == AppColors.pippin) return AppColors.pippinLight;
    if (lightTint == AppColors.twill) return AppColors.twillLight;
    if (lightTint == AppColors.echo) return AppColors.echoLight;
    return lightTint;
  }

  /// Resolves a time-of-day top background wash bound to the active bird phase:
  /// - `05:00–11:59`: Morning Roo (`#C96A5B` / `#DA8577`)
  /// - `12:00–16:59`: Afternoon Scout (`#5B82A8` / `#7EA3C7`)
  /// - `17:00–20:59`: Evening Echo (`#B87B3A` / `#D49A5A`)
  /// - `21:00–04:59`: Night Seren (`#7B74A8` / `#9D96C9`)
  factory AtmosphericSkyWash.timeOfDay({
    Key? key,
    required int hour,
    double? height,
  }) {
    if (hour >= 5 && hour < 12) {
      return AtmosphericSkyWash.domain(
        key: key,
        tint: AppColors.roo,
        darkTint: AppColors.rooLight,
        height: height,
      );
    }
    if (hour >= 12 && hour < 17) {
      return AtmosphericSkyWash.domain(
        key: key,
        tint: AppColors.scout,
        darkTint: AppColors.scoutLight,
        height: height,
      );
    }
    if (hour >= 17 && hour < 21) {
      return AtmosphericSkyWash.domain(
        key: key,
        tint: AppColors.echo,
        darkTint: AppColors.echoLight,
        height: height,
      );
    }
    return AtmosphericSkyWash.domain(
      key: key,
      tint: AppColors.seren,
      darkTint: AppColors.serenLight,
      height: height,
    );
  }

  /// Resolves a soft domain-tinted top background wash (`12–13%` Light fading to `0%`,
  /// `16%` Dark signature accent fading to `0%` over `#161615`).
  factory AtmosphericSkyWash.domain({
    Key? key,
    required Color tint,
    Color? darkTint,
    double? height,
  }) {
    final isSeren = tint == AppColors.seren;
    return AtmosphericSkyWash(
      key: key,
      lightTintColor: tint,
      lightTopAlpha: isSeren ? 0.13 : 0.12,
      darkTintColor: darkTint ?? _resolveDarkAccent(tint),
      darkTopAlpha: 0.16,
      height: height,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final baseTint = isDark ? darkTintColor : lightTintColor;
    final topAlpha = isDark ? darkTopAlpha : lightTopAlpha;
    final resolvedHeight =
        height ?? (MediaQuery.sizeOf(context).height * 0.42).clamp(300.0, 410.0);

    return IgnorePointer(
      child: SizedBox(
        height: resolvedHeight,
        width: double.infinity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0.0, 0.52, 1.0],
              colors: [
                baseTint.withValues(alpha: topAlpha),
                baseTint.withValues(alpha: topAlpha * 0.42),
                baseTint.withValues(alpha: 0.0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum AtmosphericBackdropStyle {
  dawnTreetops,
  rooSunrise,
  starryTwilight,
  mistyTwilightVignette,
  denimSkyClouds,
  sunlitCanopy,
  goldenDuskGlow,
  wovenLedger,
}

/// Tier 1 lightweight custom painter rendering layered vector Hero card motifs
/// on the right 45% of each card (`ClipRRect` clipped to 22dp card corners):
/// - `dawnTreetops`: Home Next Alarm dawn hilltop/treetop silhouettes + glowing sun circle
/// - `rooSunrise`: Roo terracotta sunrise hills + bright sun disc + radiating rays
/// - `starryTwilight`: Seren twilight lavender hills + luminous crescent moon + 4-point sparkles
/// - `mistyTwilightVignette`: circular misty twilight sky vignette for audio player
/// - `denimSkyClouds`: Scout layered crisp clouds + architectural compass arc with ticks
/// - `sunlitCanopy`: Pippin layered botanical leaf & fern fronds + crisp compass rose
/// - `goldenDuskGlow`: Echo golden-hour dusk hills + glowing study lantern + gratitude sparkles (no moon)
/// - `wovenLedger`: Twill golden-ochre woven-loom grid + concentric architectural ledger arcs
///
/// Honors [disableAnimations] (static calm painting when motion is disabled).
class AtmosphericBackdropPainter extends CustomPainter {
  final AtmosphericBackdropStyle style;
  final bool isDark;
  final bool disableAnimations;

  const AtmosphericBackdropPainter({
    required this.style,
    required this.isDark,
    this.disableAnimations = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    switch (style) {
      case AtmosphericBackdropStyle.dawnTreetops:
        _paintDawnTreetops(canvas, size);
      case AtmosphericBackdropStyle.rooSunrise:
        _paintRooSunrise(canvas, size);
      case AtmosphericBackdropStyle.starryTwilight:
        _paintStarryTwilight(canvas, size);
      case AtmosphericBackdropStyle.mistyTwilightVignette:
        _paintMistyTwilightVignette(canvas, size);
      case AtmosphericBackdropStyle.denimSkyClouds:
        _paintDenimSkyClouds(canvas, size);
      case AtmosphericBackdropStyle.sunlitCanopy:
        _paintSunlitCanopy(canvas, size);
      case AtmosphericBackdropStyle.goldenDuskGlow:
        _paintGoldenDuskGlow(canvas, size);
      case AtmosphericBackdropStyle.wovenLedger:
        _paintWovenLedger(canvas, size);
    }
  }

  void _paintDawnTreetops(Canvas canvas, Size size) {
    _paintRooDawnMotif(canvas, size);
  }

  void _paintRooSunrise(Canvas canvas, Size size) {
    _paintRooDawnMotif(canvas, size);
  }

  void _paintRooDawnMotif(Canvas canvas, Size size) {
    final hillAccent = isDark ? AppColors.rooLight : AppColors.roo;
    final sunColor = isDark ? AppColors.rooLight : const Color(0xFFE88D6E);
    final sunCenter = Offset(size.width * 0.85, size.height * 0.28);
    const sunRadius = 19.0;

    // Luminous warm rising sun disc (42%) + crisp radiating sunrise rays (34% / 30%)
    canvas.drawCircle(
      sunCenter,
      sunRadius,
      Paint()..color = sunColor.withValues(alpha: isDark ? 0.36 : 0.42),
    );
    final rayPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = hillAccent.withValues(alpha: isDark ? 0.30 : 0.34);
    for (var i = 0; i < 7; i++) {
      final angle = -math.pi * 1.10 + (math.pi * 1.20 / 6) * i;
      canvas.drawLine(
        Offset(
          sunCenter.dx + math.cos(angle) * (sunRadius + 5),
          sunCenter.dy + math.sin(angle) * (sunRadius + 5),
        ),
        Offset(
          sunCenter.dx + math.cos(angle) * (sunRadius + 13),
          sunCenter.dy + math.sin(angle) * (sunRadius + 13),
        ),
        rayPaint,
      );
    }

    // Two layered warm terracotta dawn hills (28% and 40% opacity) + crisp crest highlight
    final farHill = Path()
      ..moveTo(size.width * 0.54, size.height)
      ..quadraticBezierTo(
        size.width * 0.70,
        size.height * 0.58,
        size.width * 0.85,
        size.height * 0.68,
      )
      ..quadraticBezierTo(
        size.width * 0.94,
        size.height * 0.74,
        size.width,
        size.height * 0.61,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(farHill, Paint()..color = hillAccent.withValues(alpha: 0.28));

    final nearHill = Path()
      ..moveTo(size.width * 0.64, size.height)
      ..quadraticBezierTo(
        size.width * 0.81,
        size.height * 0.71,
        size.width,
        size.height * 0.77,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      nearHill,
      Paint()..color = hillAccent.withValues(alpha: 0.40),
    );
    final nearCrest = Path()
      ..moveTo(size.width * 0.64, size.height)
      ..quadraticBezierTo(
        size.width * 0.81,
        size.height * 0.71,
        size.width,
        size.height * 0.77,
      );
    canvas.drawPath(
      nearCrest,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = Colors.white.withValues(alpha: isDark ? 0.14 : 0.42),
    );
  }

  void _paintStarryTwilight(Canvas canvas, Size size) {
    final accent = isDark ? AppColors.serenLight : AppColors.seren;

    // Layered twilight lavender hills along bottom-right (28% and 40%)
    final farHill = Path()
      ..moveTo(size.width * 0.55, size.height)
      ..quadraticBezierTo(
        size.width * 0.71,
        size.height * 0.62,
        size.width * 0.85,
        size.height * 0.72,
      )
      ..quadraticBezierTo(
        size.width * 0.94,
        size.height * 0.78,
        size.width,
        size.height * 0.65,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(farHill, Paint()..color = accent.withValues(alpha: 0.28));

    final nearHill = Path()
      ..moveTo(size.width * 0.65, size.height)
      ..quadraticBezierTo(
        size.width * 0.82,
        size.height * 0.74,
        size.width,
        size.height * 0.79,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(nearHill, Paint()..color = accent.withValues(alpha: 0.40));

    // Soft periwinkle halo + crisp luminous white crescent moon (94%)
    final moonCenter = Offset(size.width * 0.84, size.height * 0.24);
    canvas.drawCircle(
      moonCenter,
      21,
      Paint()..color = accent.withValues(alpha: 0.30),
    );
    final moonPath = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: moonCenter, radius: 13.5)),
      Path()
        ..addOval(
          Rect.fromCircle(
            center: moonCenter.translate(5.5, -3.5),
            radius: 11.8,
          ),
        ),
    );
    canvas.drawPath(
      moonPath,
      Paint()..color = Colors.white.withValues(alpha: isDark ? 0.90 : 0.94),
    );

    // Distinct 4-point star sparkles (#7B74A8 @ 42% + #FFFFFF @ 85%)
    final accentStarPaint = Paint()..color = accent.withValues(alpha: 0.42);
    final whiteStarPaint = Paint()..color = Colors.white.withValues(alpha: 0.85);

    _drawSparkle(
      canvas,
      Offset(size.width * 0.68, size.height * 0.16),
      5.2,
      accentStarPaint,
    );
    _drawSparkle(
      canvas,
      Offset(size.width * 0.92, size.height * 0.15),
      4.6,
      whiteStarPaint,
    );
    if (!disableAnimations) {
      _drawSparkle(
        canvas,
        Offset(size.width * 0.73, size.height * 0.34),
        4.4,
        whiteStarPaint,
      );
    }
    canvas.drawCircle(
      Offset(size.width * 0.91, size.height * 0.39),
      2.1,
      accentStarPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.63, size.height * 0.28),
      1.9,
      whiteStarPaint,
    );
  }

  void _paintMistyTwilightVignette(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: const [
          Color(0xFF3E3B59),
          Color(0xFF28263A),
          Color(0xFF1D1C29),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    // Soft moonlit mist band
    final mistPaint = Paint()
      ..color = AppColors.serenLight.withValues(alpha: 0.22);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.55, size.height * 0.72),
        width: size.width * 1.15,
        height: size.height * 0.34,
      ),
      mistPaint,
    );

    final starPaint = Paint()
      ..color = const Color(0xFFF7F5F0).withValues(alpha: 0.75);
    canvas.drawCircle(
      Offset(size.width * 0.30, size.height * 0.28),
      1.3,
      starPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.68, size.height * 0.24),
      1.6,
      starPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.50, size.height * 0.42),
      1.0,
      starPaint,
    );
  }

  void _paintDenimSkyClouds(Canvas canvas, Size size) {
    final accent = isDark ? AppColors.scoutLight : AppColors.scout;

    // 3 smooth parallel architectural breeze/wind wave strokes tucked into lower-right (22–28%)
    final waveAlphas = [0.22, 0.28, 0.24];
    final waveWidths = [1.5, 1.8, 1.4];
    final yBases = [0.46, 0.56, 0.66];
    final xStarts = [0.56, 0.50, 0.60];

    for (var i = 0; i < 3; i++) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = waveWidths[i]
        ..strokeCap = StrokeCap.round
        ..color = accent.withValues(alpha: waveAlphas[i]);
      final y0 = size.height * yBases[i];
      final x0 = size.width * xStarts[i];
      final xSpan = size.width - x0;
      final wave = Path()
        ..moveTo(x0, y0 + 6)
        ..cubicTo(
          x0 + xSpan * 0.28,
          y0 - 8,
          x0 + xSpan * 0.56,
          y0 + 10,
          size.width * 0.96,
          y0 - 3,
        );
      canvas.drawPath(wave, paint);
    }

    // Crisp compass horizon arc with degree ticks tucked in lower-right (26–30%)
    final compassCenter = Offset(size.width * 0.86, size.height * 0.94);
    const compassRadius = 56.0;
    final compassPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = accent.withValues(alpha: isDark ? 0.26 : 0.30);
    canvas.drawArc(
      Rect.fromCircle(center: compassCenter, radius: compassRadius),
      math.pi * 1.06,
      math.pi * 0.88,
      false,
      compassPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: compassCenter, radius: compassRadius - 10),
      math.pi * 1.12,
      math.pi * 0.76,
      false,
      compassPaint..strokeWidth = 1.1,
    );
    for (var i = 0; i <= 10; i++) {
      final angle = math.pi * 1.08 + (math.pi * 0.84 / 10) * i;
      final tickLen = i.isEven ? 7.0 : 4.0;
      canvas.drawLine(
        Offset(
          compassCenter.dx + math.cos(angle) * (compassRadius - tickLen),
          compassCenter.dy + math.sin(angle) * (compassRadius - tickLen),
        ),
        Offset(
          compassCenter.dx + math.cos(angle) * compassRadius,
          compassCenter.dy + math.sin(angle) * compassRadius,
        ),
        compassPaint,
      );
    }
  }

  void _paintSunlitCanopy(Canvas canvas, Size size) {
    final accent = isDark ? AppColors.pippinLight : AppColors.pippin;

    // Layered botanical leaf & fern fronds overlapping from right / bottom-right edge
    final backFrond = Path()
      ..moveTo(size.width * 0.62, size.height)
      ..quadraticBezierTo(
        size.width * 0.66,
        size.height * 0.56,
        size.width * 0.86,
        size.height * 0.48,
      )
      ..quadraticBezierTo(
        size.width * 0.80,
        size.height * 0.84,
        size.width * 0.72,
        size.height,
      )
      ..close();
    canvas.drawPath(backFrond, Paint()..color = accent.withValues(alpha: 0.30));

    final topCanopyLeaf = Path()
      ..moveTo(size.width * 0.72, 0)
      ..quadraticBezierTo(
        size.width * 0.80,
        size.height * 0.30,
        size.width,
        size.height * 0.22,
      )
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(
      topCanopyLeaf,
      Paint()..color = accent.withValues(alpha: 0.30),
    );

    final frontLeaf = Path()
      ..moveTo(size.width * 0.76, size.height)
      ..quadraticBezierTo(
        size.width * 0.82,
        size.height * 0.60,
        size.width,
        size.height * 0.50,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(frontLeaf, Paint()..color = accent.withValues(alpha: 0.42));

    // Overlapping fern leaflet pair on right edge
    final frondLeaf = Path()
      ..moveTo(size.width * 0.90, size.height * 0.46)
      ..quadraticBezierTo(
        size.width * 0.78,
        size.height * 0.36,
        size.width * 0.75,
        size.height * 0.22,
      )
      ..quadraticBezierTo(
        size.width * 0.89,
        size.height * 0.28,
        size.width * 0.94,
        size.height * 0.44,
      )
      ..close();
    canvas.drawPath(frondLeaf, Paint()..color = accent.withValues(alpha: 0.34));

    // Crisp explorer compass rose on upper-mid right
    final roseCenter = Offset(size.width * 0.82, size.height * 0.34);
    final roseStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..color = accent.withValues(alpha: 0.38);
    canvas.drawCircle(roseCenter, 19, roseStroke);
    canvas.drawCircle(roseCenter, 11, roseStroke..strokeWidth = 1.0);
    canvas.drawLine(
      roseCenter.translate(0, -24),
      roseCenter.translate(0, 24),
      roseStroke,
    );
    canvas.drawLine(
      roseCenter.translate(-24, 0),
      roseCenter.translate(24, 0),
      roseStroke,
    );
    _drawSparkle(
      canvas,
      roseCenter,
      14,
      Paint()..color = accent.withValues(alpha: 0.38),
    );
  }

  void _paintGoldenDuskGlow(Canvas canvas, Size size) {
    final accent = isDark ? AppColors.echoLight : AppColors.echo;

    // Warm golden-hour dusk hills along bottom-right (no moon)
    final farHill = Path()
      ..moveTo(size.width * 0.56, size.height)
      ..quadraticBezierTo(
        size.width * 0.72,
        size.height * 0.62,
        size.width * 0.86,
        size.height * 0.72,
      )
      ..quadraticBezierTo(
        size.width * 0.94,
        size.height * 0.77,
        size.width,
        size.height * 0.66,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(farHill, Paint()..color = accent.withValues(alpha: 0.28));

    final nearHill = Path()
      ..moveTo(size.width * 0.65, size.height)
      ..quadraticBezierTo(
        size.width * 0.82,
        size.height * 0.74,
        size.width,
        size.height * 0.80,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(nearHill, Paint()..color = accent.withValues(alpha: 0.40));

    // Glowing hanging study lantern silhouette + warm amber radial halo (36%)
    final lanternAnchor = Offset(size.width * 0.85, 0);
    final lanternCore = Offset(size.width * 0.85, size.height * 0.34);
    final glowRect = Rect.fromCircle(center: lanternCore, radius: 36);
    canvas.drawCircle(
      lanternCore,
      36,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFD49A5A).withValues(alpha: 0.36),
            Colors.transparent,
          ],
        ).createShader(glowRect),
    );

    final lanternPaint = Paint()..color = accent.withValues(alpha: 0.42);
    final cordPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = accent.withValues(alpha: 0.42);
    canvas.drawLine(lanternAnchor, lanternCore.translate(0, -14), cordPaint);
    canvas.drawCircle(lanternCore.translate(0, -14), 3.5, cordPaint);

    final lanternBody = Path()
      ..moveTo(lanternCore.dx - 10, lanternCore.dy - 10)
      ..lineTo(lanternCore.dx + 10, lanternCore.dy - 10)
      ..lineTo(lanternCore.dx + 12, lanternCore.dy + 13)
      ..lineTo(lanternCore.dx - 12, lanternCore.dy + 13)
      ..close();
    canvas.drawPath(lanternBody, lanternPaint);
    canvas.drawArc(
      Rect.fromCircle(center: lanternCore.translate(0, -10), radius: 10),
      math.pi,
      math.pi,
      true,
      lanternPaint,
    );
    canvas.drawCircle(
      lanternCore.translate(0, 2),
      4.5,
      Paint()..color = Colors.white.withValues(alpha: isDark ? 0.70 : 0.82),
    );
    canvas.drawLine(
      lanternCore.translate(-14, 14),
      lanternCore.translate(14, 14),
      cordPaint..strokeWidth = 1.8,
    );

    // Floating golden gratitude pebbles & firefly sparkles (#B87B3A @ 42% + #FFFFFF @ 82%)
    final pebblePaint = Paint()..color = accent.withValues(alpha: 0.42);
    final whiteSparklePaint =
        Paint()..color = Colors.white.withValues(alpha: 0.82);
    _drawSparkle(
      canvas,
      Offset(size.width * 0.69, size.height * 0.22),
      4.8,
      pebblePaint,
    );
    _drawSparkle(
      canvas,
      Offset(size.width * 0.93, size.height * 0.26),
      4.0,
      whiteSparklePaint,
    );
    if (!disableAnimations) {
      _drawSparkle(
        canvas,
        Offset(size.width * 0.64, size.height * 0.42),
        3.8,
        whiteSparklePaint,
      );
    }
    canvas.drawCircle(
      Offset(size.width * 0.75, size.height * 0.48),
      2.6,
      pebblePaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.92, size.height * 0.48),
      2.2,
      whiteSparklePaint,
    );
  }

  void _paintWovenLedger(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    // Warm golden-ochre radial glow tucked to the right 40%
    final sheenPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.84, -0.35),
        radius: 0.68,
        colors: [
          AppColors.twillLight.withValues(alpha: 0.26),
          AppColors.twill.withValues(alpha: 0.10),
          Colors.transparent,
        ],
      ).createShader(rect);
    canvas.drawRect(rect, sheenPaint);

    // Woven-loom geometric cross-hatch strictly confined to right 40%
    final loomPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.90
      ..color = AppColors.twillLight.withValues(alpha: 0.20);
    final startX = size.width * 0.60;
    for (var x = startX; x <= size.width; x += 18.0) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), loomPaint);
    }
    for (var y = 16.0; y < size.height; y += 18.0) {
      canvas.drawLine(Offset(startX, y), Offset(size.width, y), loomPaint);
    }

    // Concentric architectural ledger arcs tucked cleanly in lower-right
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35
      ..color = AppColors.twillLight.withValues(alpha: 0.24);
    final arcCenter = Offset(size.width * 0.88, size.height * 0.76);
    canvas.drawCircle(arcCenter, 36, arcPaint);
    canvas.drawCircle(arcCenter, 58, arcPaint);
  }

  void _drawSparkle(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    for (var i = 0; i < 4; i++) {
      final angle = (i * math.pi) / 2;
      final outer = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      final nextAngle = angle + math.pi / 4;
      final inner = Offset(
        center.dx + math.cos(nextAngle) * (radius * 0.30),
        center.dy + math.sin(nextAngle) * (radius * 0.30),
      );
      if (i == 0) {
        path.moveTo(outer.dx, outer.dy);
      } else {
        path.lineTo(outer.dx, outer.dy);
      }
      path.lineTo(inner.dx, inner.dy);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant AtmosphericBackdropPainter oldDelegate) {
    return oldDelegate.style != style ||
        oldDelegate.isDark != isDark ||
        oldDelegate.disableAnimations != disableAnimations;
  }
}

/// Tier 3 Open-Canvas primitive: clean unboxed utility row with thin minimalist
/// line icon (`20–22dp`), crisp title-first typography, quiet right-aligned
/// metadata or compact action pill, `0.5dp` hairline divider, and `>= 48dp` tap
/// target. Zero illustrations or cartoon clip-art.
class SanctuaryHairlineRow extends StatelessWidget {
  final Key? rowKey;
  final IconData? icon;
  final Color? iconColor;
  final Widget? leading;
  final String title;
  final bool strikethroughTitle;
  final String? subtitle;
  final String? trailingValue;
  final Color? trailingDotColor;
  final bool trailingTabular;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showDivider;
  final double dividerIndent;
  final EdgeInsetsGeometry padding;

  const SanctuaryHairlineRow({
    super.key,
    this.rowKey,
    this.icon,
    this.iconColor,
    this.leading,
    required this.title,
    this.strikethroughTitle = false,
    this.subtitle,
    this.trailingValue,
    this.trailingDotColor,
    this.trailingTabular = false,
    this.trailing,
    this.onTap,
    this.showDivider = true,
    this.dividerIndent = 0,
    this.padding = const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
  });

  @override
  Widget build(BuildContext context) {
    final textPrimary = AppColors.textPrimary(context);
    final textSecondary = AppColors.textSecondary(context);

    final rowContent = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            if (leading != null)
              leading!
            else if (icon != null) ...[
              SizedBox(
                width: 28,
                child: Icon(
                  icon,
                  size: 21,
                  color: iconColor ?? textSecondary,
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      decoration: strikethroughTitle
                          ? TextDecoration.lineThrough
                          : null,
                      color: strikethroughTitle ? textSecondary : textPrimary,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: textSecondary,
                        fontFeatures: trailingTabular
                            ? const [FontFeature.tabularFigures()]
                            : null,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailingValue != null && trailingValue!.isNotEmpty) ...[
              const SizedBox(width: 10),
              if (trailingDotColor != null) ...[
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: trailingDotColor,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Text(
                  trailingValue!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: textSecondary,
                    fontFeatures: trailingTabular
                        ? const [FontFeature.tabularFigures()]
                        : null,
                  ),
                ),
              ),
            ],
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ],
          ],
        ),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onTap != null)
          InkWell(
            key: rowKey,
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: rowContent,
          )
        else
          KeyedSubtree(
            key: rowKey,
            child: rowContent,
          ),
        if (showDivider)
          Divider(
            height: 0.5,
            thickness: 0.5,
            indent: dividerIndent,
            color: AppColors.hairline(context),
          ),
      ],
    );
  }
}

/// Tier 2 Anchored Mascot helper: renders a bird sprite perched naturally along
/// the top-right edge of a Hero card inside a `Stack(clipBehavior: Clip.none)`
/// with a subtle elliptical ground contact shadow and zero bounding box.
class SanctuaryPerchedBird extends StatelessWidget {
  final Key? birdKey;
  final String assetPath;
  final IconData fallbackIcon;
  final Color fallbackColor;
  final double top;
  final double right;
  final double size;

  const SanctuaryPerchedBird({
    super.key,
    this.birdKey,
    required this.assetPath,
    required this.fallbackIcon,
    required this.fallbackColor,
    this.top = -58,
    this.right = 12,
    this.size = 92,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Positioned(
      top: top,
      right: right,
      child: IgnorePointer(
        child: SizedBox(
          key: birdKey,
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Positioned(
                bottom: 6,
                child: Container(
                  width: size * 0.56,
                  height: 9,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.10),
                  ),
                ),
              ),
              Image.asset(
                assetPath,
                width: size - 2,
                height: size - 2,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Icon(
                  fallbackIcon,
                  size: size * 0.5,
                  color: fallbackColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared open-canvas Bird House header (`<- NESTIN`, `27sp` house title, `14sp`
/// subtitle with `112dp` right reserve so the perched mascot never collides).
class SanctuaryHouseHeader extends StatelessWidget {
  final Key? backButtonKey;
  final String title;
  final String subtitle;
  final String brandUpperLabel;

  const SanctuaryHouseHeader({
    super.key,
    this.backButtonKey,
    required this.title,
    required this.subtitle,
    this.brandUpperLabel = 'NESTIN',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            BackButton(
              key: backButtonKey,
              color: AppColors.textPrimary(context),
            ),
            const SizedBox(width: 2),
            Text(
              brandUpperLabel,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.6,
                color: AppColors.textSecondary(context),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 6, 112, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 27,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  color: AppColors.textPrimary(context),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: AppColors.textSecondary(context),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
