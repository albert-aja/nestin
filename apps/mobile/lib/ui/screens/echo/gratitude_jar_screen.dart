import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/gratitude_pebble.dart';
import '../../../data/models/journal_entry.dart';
import '../../../providers/journal_provider.dart';
import '../../widgets/sanctuary_primitives.dart';
import '../journal/diary_entries_screen.dart';
import '../nest/bird_house_shared.dart';

/// Handcrafted apothecary glass Gratitude Jar filled with organic sea-glass
/// pebbles derived from unlocked [JournalEntry.gratitudeNote] reflections.
class EchoGratitudeJarVisual extends StatelessWidget {
  final List<GratitudePebble> pebbles;
  final double shakeProgress;
  final double width;
  final double height;
  final GratitudePebble? highlightedPebble;

  const EchoGratitudeJarVisual({
    super.key,
    required this.pebbles,
    this.shakeProgress = 0.0,
    this.width = 186,
    this.height = 220,
    this.highlightedPebble,
  });

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final t = disableAnimations ? 0.0 : shakeProgress.clamp(0.0, 1.0);
    final decay = 1.0 - t;
    final angle = sin(t * pi * 6) * 0.085 * decay;
    final dx = sin(t * pi * 6) * 6.5 * decay;
    final dy = -sin(t * pi * 4).abs() * 5.0 * decay;
    final isDark = AppColors.isDark(context);

    return Transform.translate(
      offset: Offset(dx, dy),
      child: Transform.rotate(
        angle: angle,
        child: SizedBox(
          width: width,
          height: height,
          child: CustomPaint(
            painter: _EchoGratitudeJarPainter(
              pebbles: pebbles,
              shakeProgress: t,
              isDark: isDark,
              highlightedPebbleId: highlightedPebble?.entryId,
            ),
          ),
        ),
      ),
    );
  }
}

class _EchoGratitudeJarPainter extends CustomPainter {
  final List<GratitudePebble> pebbles;
  final double shakeProgress;
  final bool isDark;
  final String? highlightedPebbleId;

  const _EchoGratitudeJarPainter({
    required this.pebbles,
    required this.shakeProgress,
    required this.isDark,
    this.highlightedPebbleId,
  });

  Path _buildJarBodyPath(double w, double h) {
    final baseBottom = h * 0.945;
    return Path()
      ..moveTo(w * 0.355, h * 0.145)
      ..lineTo(w * 0.355, h * 0.185)
      ..cubicTo(
        w * 0.355,
        h * 0.220,
        w * 0.135,
        h * 0.235,
        w * 0.135,
        h * 0.355,
      )
      ..lineTo(w * 0.135, h * 0.775)
      ..cubicTo(
        w * 0.135,
        h * 0.895,
        w * 0.215,
        baseBottom,
        w * 0.340,
        baseBottom,
      )
      ..lineTo(w * 0.660, baseBottom)
      ..cubicTo(
        w * 0.785,
        baseBottom,
        w * 0.865,
        h * 0.895,
        w * 0.865,
        h * 0.775,
      )
      ..lineTo(w * 0.865, h * 0.355)
      ..cubicTo(
        w * 0.865,
        h * 0.235,
        w * 0.645,
        h * 0.220,
        w * 0.645,
        h * 0.185,
      )
      ..lineTo(w * 0.645, h * 0.145)
      ..close();
  }

  Path _buildInnerGlassClipPath(double w, double h) {
    final baseBottom = h * 0.922;
    return Path()
      ..moveTo(w * 0.378, h * 0.175)
      ..lineTo(w * 0.378, h * 0.200)
      ..cubicTo(
        w * 0.378,
        h * 0.235,
        w * 0.165,
        h * 0.252,
        w * 0.165,
        h * 0.365,
      )
      ..lineTo(w * 0.165, h * 0.772)
      ..cubicTo(
        w * 0.165,
        h * 0.875,
        w * 0.235,
        baseBottom,
        w * 0.345,
        baseBottom,
      )
      ..lineTo(w * 0.655, baseBottom)
      ..cubicTo(
        w * 0.765,
        baseBottom,
        w * 0.835,
        h * 0.875,
        w * 0.835,
        h * 0.772,
      )
      ..lineTo(w * 0.835, h * 0.365)
      ..cubicTo(
        w * 0.835,
        h * 0.252,
        w * 0.622,
        h * 0.235,
        w * 0.622,
        h * 0.200,
      )
      ..lineTo(w * 0.622, h * 0.175)
      ..close();
  }

  Path _buildCorkPath(double w, double h) {
    final topL = w * 0.332;
    final topR = w * 0.668;
    final botL = w * 0.372;
    final botR = w * 0.628;
    final topY = h * 0.032;
    final botY = h * 0.192;
    final bevel = w * 0.028;

    return Path()
      ..moveTo(topL + bevel, topY)
      ..lineTo(topR - bevel, topY)
      ..quadraticBezierTo(topR, topY, topR, topY + bevel)
      ..lineTo(botR, botY - bevel * 0.6)
      ..quadraticBezierTo(botR, botY, botR - bevel, botY)
      ..lineTo(botL + bevel, botY)
      ..quadraticBezierTo(botL, botY, botL, botY - bevel * 0.6)
      ..lineTo(topL, topY + bevel)
      ..quadraticBezierTo(topL, topY, topL + bevel, topY)
      ..close();
  }

  /// Generates a deterministic asymmetric sea-glass / river-stone outline
  /// centered around [Offset.zero] with base half-axes [rx] and [ry].
  Path _buildOrganicStonePath(double rx, double ry, int seed) {
    double jitter(int salt, double amp) {
      final hash = ((seed * 37) ^ (salt * 101)) & 0xFF;
      return 1.0 + ((hash / 255.0) * 2.0 - 1.0) * amp;
    }

    const segments = 7;
    final pts = <Offset>[];
    for (var i = 0; i < segments; i++) {
      final angle = (2 * pi * i) / segments;
      final rScaleX = rx * jitter(i * 3 + 1, 0.16);
      final rScaleY = ry * jitter(i * 5 + 2, 0.18);
      pts.add(Offset(cos(angle) * rScaleX, sin(angle) * rScaleY));
    }

    final path = Path();
    Offset mid(Offset a, Offset b) => Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);

    final startMid = mid(pts.last, pts.first);
    path.moveTo(startMid.dx, startMid.dy);
    for (var i = 0; i < segments; i++) {
      final curr = pts[i];
      final next = pts[(i + 1) % segments];
      final m = mid(curr, next);
      path.quadraticBezierTo(curr.dx, curr.dy, m.dx, m.dy);
    }
    path.close();
    return path;
  }

  void _paintGroundedShadow(Canvas canvas, double w, double h) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.962),
        width: w * 0.64,
        height: h * 0.052,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.42 : 0.13)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.950),
        width: w * 0.48,
        height: h * 0.022,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.34 : 0.09)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
  }

  void _paintCorkStopper(Canvas canvas, double w, double h) {
    final corkPath = _buildCorkPath(w, h);
    final corkBounds = corkPath.getBounds();

    canvas.drawPath(
      corkPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFC88F52),
            Color(0xFFB87B3A),
            Color(0xFF8F5B24),
          ],
          stops: [0.0, 0.52, 1.0],
        ).createShader(corkBounds),
    );

    canvas.save();
    canvas.clipPath(corkPath);

    // Subtle warm bevel highlight on top cork crown
    canvas.drawRect(
      Rect.fromLTWH(corkBounds.left, corkBounds.top, corkBounds.width, h * 0.020),
      Paint()..color = Colors.white.withValues(alpha: 0.18),
    );

    // Subtle cork grain speckles
    for (var i = 0; i < 14; i++) {
      final sx = corkBounds.left +
          corkBounds.width * (0.14 + (((i * 29) % 73) / 100.0));
      final sy = corkBounds.top +
          corkBounds.height * (0.18 + (((i * 41) % 68) / 100.0));
      final r = (w * 0.006) + ((i % 3) * w * 0.0022);
      canvas.drawCircle(
        Offset(sx, sy),
        r,
        Paint()
          ..color = (i.isEven
                  ? const Color(0xFF5D3812)
                  : const Color(0xFFE6BD8D))
              .withValues(alpha: i.isEven ? 0.28 : 0.22),
      );
    }

    canvas.restore();
  }

  void _paintOrganicPebbles(Canvas canvas, double w, double h) {
    final innerClip = _buildInnerGlassClipPath(w, h);
    canvas.save();
    canvas.clipPath(innerClip);

    final visiblePebbles = pebbles.take(24).toList();
    final innerLeft = w * 0.235;
    final innerWidth = w * 0.530;
    final baseBottom = h * 0.878;
    const cols = 4;
    final rowSpacing = h * 0.082;

    for (var i = 0; i < visiblePebbles.length; i++) {
      final pebble = visiblePebbles[i];
      final row = i ~/ cols;
      final col = i % cols;
      final seed = pebble.entryId.codeUnits.fold<int>(i + 17, (a, b) => a * 31 + b);

      // Vary stone proportions subtly for a natural hand-gathered sea-glass feel
      final aspectFactor = 0.88 + ((seed % 5) * 0.06);
      final baseRx = w * 0.095 * aspectFactor;
      final baseRy = h * 0.044 * (1.12 - ((seed % 4) * 0.06));

      final staggerX = (row.isOdd ? 0.5 : 0.0) * (innerWidth / cols) * 0.42;
      final jitterX = (((seed % 9) - 4) * (w * 0.008));
      final cx = (innerLeft +
              (innerWidth / (cols - 0.15)) * (col + 0.18) +
              staggerX +
              jitterX)
          .clamp(w * 0.23, w * 0.77);

      // Outer columns settle slightly along the curved rounded jar base
      final normalizedOffset = ((cx - w * 0.5) / (w * 0.30)).clamp(-1.0, 1.0);
      final curveLift = normalizedOffset * normalizedOffset * (h * 0.014);

      final bounce = shakeProgress > 0
          ? -sin((shakeProgress * pi * 5) + (i * 0.9)).abs() *
                (h * 0.055) *
                (1.0 - shakeProgress)
          : 0.0;
      final cy = baseBottom - curveLift - (row * rowSpacing) + bounce;

      // Resting tilt between -14° and +14° (-0.244 to +0.244 rad)
      final restingTilt = (((seed % 29) - 14) / 14.0) * 0.244;
      final rot = restingTilt +
          (shakeProgress > 0
              ? sin(shakeProgress * pi * 6 + i) * 0.16 * (1 - shakeProgress)
              : 0.0);

      final isHighlighted =
          highlightedPebbleId != null && pebble.entryId == highlightedPebbleId;
      final scale = isHighlighted ? 1.14 : 1.0;

      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(rot);

      final stonePath = _buildOrganicStonePath(baseRx * scale, baseRy * scale, seed);
      final stoneBounds = stonePath.getBounds();

      // Subtle grounded shadow underneath each stacked stone
      canvas.drawPath(
        stonePath.shift(Offset(0, h * 0.009)),
        Paint()..color = Colors.black.withValues(alpha: isDark ? 0.26 : 0.12),
      );

      final c = pebble.color;
      canvas.drawPath(
        stonePath,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.32, -0.38),
            radius: 0.95,
            colors: [
              Color.lerp(c, Colors.white, 0.32)!.withValues(alpha: 0.94),
              c.withValues(alpha: 0.92),
              Color.lerp(c, const Color(0xFF232220), 0.24)!.withValues(alpha: 0.95),
            ],
            stops: const [0.0, 0.58, 1.0],
          ).createShader(stoneBounds),
      );

      // Frosted top-left sea-glass light catch
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(-baseRx * 0.26 * scale, -baseRy * 0.26 * scale),
          width: baseRx * 0.44 * scale,
          height: baseRy * 0.28 * scale,
        ),
        Paint()..color = Colors.white.withValues(alpha: isDark ? 0.28 : 0.38),
      );

      if (isHighlighted) {
        canvas.drawPath(
          stonePath,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8
            ..color = Colors.white.withValues(alpha: 0.92),
        );
      }

      canvas.restore();
    }

    canvas.restore();
  }

  void _paintGlassReflectionsAndRim(
    Canvas canvas,
    double w,
    double h,
    Path bodyPath,
  ) {
    final rimRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.318, h * 0.126, w * 0.364, h * 0.042),
      Radius.circular(w * 0.024),
    );

    // Glass outer contour stroke
    canvas.drawPath(
      bodyPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.75
        ..strokeJoin = StrokeJoin.round
        ..color = isDark
            ? Colors.white.withValues(alpha: 0.22)
            : const Color(0xFF8C7B6B).withValues(alpha: 0.24),
    );

    // Curved left vertical specular glass highlight streak
    final leftSpecular = Path()
      ..moveTo(w * 0.372, h * 0.205)
      ..cubicTo(
        w * 0.245,
        h * 0.245,
        w * 0.188,
        h * 0.305,
        w * 0.188,
        h * 0.415,
      )
      ..lineTo(w * 0.188, h * 0.770)
      ..cubicTo(
        w * 0.188,
        h * 0.855,
        w * 0.240,
        h * 0.895,
        w * 0.312,
        h * 0.908,
      );
    canvas.drawPath(
      leftSpecular,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * 0.030
        ..color = Colors.white.withValues(alpha: isDark ? 0.18 : 0.56),
    );
    canvas.drawPath(
      leftSpecular,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * 0.011
        ..color = Colors.white.withValues(alpha: isDark ? 0.26 : 0.76),
    );

    // Subtle upper-right shoulder rim glint
    final rightShoulderGlint = Path()
      ..moveTo(w * 0.710, h * 0.240)
      ..cubicTo(
        w * 0.785,
        h * 0.268,
        w * 0.818,
        h * 0.318,
        w * 0.818,
        h * 0.390,
      );
    canvas.drawPath(
      rightShoulderGlint,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * 0.016
        ..color = Colors.white.withValues(alpha: isDark ? 0.16 : 0.42),
    );

    // Rolled apothecary glass rim lip wrapping the neck over cork bottom
    canvas.drawRRect(
      rimRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? [
                  Colors.white.withValues(alpha: 0.28),
                  const Color(0xFFD49A5A).withValues(alpha: 0.18),
                  Colors.white.withValues(alpha: 0.12),
                ]
              : [
                  Colors.white.withValues(alpha: 0.85),
                  const Color(0xFFF3E7D8).withValues(alpha: 0.78),
                  const Color(0xFFBFA890).withValues(alpha: 0.55),
                ],
        ).createShader(rimRect.outerRect),
    );
    canvas.drawRRect(
      rimRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = isDark
            ? Colors.white.withValues(alpha: 0.28)
            : const Color(0xFF8C7B6B).withValues(alpha: 0.34),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bodyPath = _buildJarBodyPath(w, h);
    final bodyBounds = bodyPath.getBounds();

    _paintGroundedShadow(canvas, w, h);

    // Draw cork stopper before translucent glass body/rim so neck overlaps cork
    _paintCorkStopper(canvas, w, h);

    // Translucent warm amber-walnut interior wash
    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  const Color(0xFFD49A5A).withValues(alpha: 0.11),
                  const Color(0xFF282522).withValues(alpha: 0.58),
                  const Color(0xFFD49A5A).withValues(alpha: 0.14),
                ]
              : [
                  Colors.white.withValues(alpha: 0.68),
                  const Color(0xFFB87B3A).withValues(alpha: 0.10),
                  const Color(0xFFD49A5A).withValues(alpha: 0.15),
                ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(bodyBounds),
    );

    // Curved bottom glass thickness band inside lower jar wall
    canvas.save();
    canvas.clipPath(bodyPath);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.942),
        width: w * 0.64,
        height: h * 0.065,
      ),
      Paint()
        ..color = (isDark ? const Color(0xFFD49A5A) : Colors.white)
            .withValues(alpha: isDark ? 0.10 : 0.34),
    );
    canvas.restore();

    _paintOrganicPebbles(canvas, w, h);
    _paintGlassReflectionsAndRim(canvas, w, h, bodyPath);
  }

  @override
  bool shouldRepaint(covariant _EchoGratitudeJarPainter oldDelegate) {
    return oldDelegate.pebbles.length != pebbles.length ||
        oldDelegate.shakeProgress != shakeProgress ||
        oldDelegate.isDark != isDark ||
        oldDelegate.highlightedPebbleId != highlightedPebbleId;
  }
}

/// Dedicated, dock-free Open-Canvas Sanctuary screen for Echo's Gratitude Jar.
/// Supports tapping/shaking the handcrafted apothecary jar, drawing a random
/// non-repeating memory pebble, quick-dropping gratitude reflections, and
/// browsing all saved pebbles cleanly on the open canvas.
class GratitudeJarScreen extends StatefulWidget {
  final JournalMood? triggeredByMood;
  final bool autoShake;
  final Random? random;
  final VoidCallback? onCreateReflection;
  final void Function(GratitudePebble pebble)? onOpenEntry;

  const GratitudeJarScreen({
    super.key,
    this.triggeredByMood,
    this.autoShake = false,
    this.random,
    this.onCreateReflection,
    this.onOpenEntry,
  });

  static Future<void> push(
    BuildContext context, {
    JournalMood? triggeredByMood,
    bool autoShake = false,
    Random? random,
    VoidCallback? onCreateReflection,
    void Function(GratitudePebble pebble)? onOpenEntry,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GratitudeJarScreen(
          triggeredByMood: triggeredByMood,
          autoShake: autoShake,
          random: random,
          onCreateReflection: onCreateReflection,
          onOpenEntry: onOpenEntry,
        ),
      ),
    );
  }

  @override
  State<GratitudeJarScreen> createState() => _GratitudeJarScreenState();
}

class _GratitudeJarScreenState extends State<GratitudeJarScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;
  final TextEditingController _dropController = TextEditingController();
  GratitudePebble? _pickedPebble;
  int _pickCount = 0;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    if (widget.autoShake) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _shakeAndPick(withHaptics: false);
      });
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _dropController.dispose();
    super.dispose();
  }

  bool get _disableAnimations =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  String _moodLabel(AppLocalizations l10n, JournalMood mood) {
    return switch (mood) {
      JournalMood.great => l10n.tr('great_2'),
      JournalMood.good => l10n.tr('good'),
      JournalMood.neutral => l10n.tr('neutral'),
      JournalMood.low => l10n.tr('low_2'),
      JournalMood.tough => l10n.tr('tough'),
    };
  }

  Future<void> _dropQuickPebble() async {
    final text = _dropController.text.trim();
    if (text.isEmpty) return;
    final provider = tryReadProvider<JournalProvider>(context);
    if (provider == null) return;
    final l10n = context.l10n;
    final now = DateTime.now();
    await provider.addJournalEntry(
      JournalEntry(
        id: const Uuid().v4(),
        title: text,
        content: text,
        gratitudeNote: text,
        date: now,
        mood: JournalMood.good,
        createdAt: now,
        updatedAt: now,
      ),
    );
    if (!mounted) return;
    _dropController.clear();
    HapticFeedback.lightImpact();
    if (!_disableAnimations) {
      _shakeController.forward(from: 0.0);
    }
    ScaffoldMessenger.maybeOf(context)
      ?..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.tr('w4_jar_dropped_toast')),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _shakeAndPick({bool withHaptics = true}) {
    final provider = tryReadProvider<JournalProvider>(context);
    if (provider == null) return;
    final pebbles = provider.getGratitudePebbles();
    if (withHaptics) {
      HapticFeedback.mediumImpact();
    }
    if (!_disableAnimations) {
      _shakeController.forward(from: 0.0);
    }
    if (pebbles.isEmpty) {
      return;
    }

    final picked = provider.pickRandomGratitudePebble(
      random: widget.random,
      excludeEntryId: _pickedPebble?.entryId,
    );
    setState(() {
      _pickedPebble = picked;
      _pickCount += 1;
    });
  }

  void _openPebbleSourceEntry(GratitudePebble pebble) {
    if (widget.onOpenEntry != null) {
      Navigator.of(context).maybePop();
      widget.onOpenEntry!(pebble);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DiaryEntriesScreen(
          standalone: true,
          initialOpenEntryId: pebble.entryId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = tryWatchProvider<JournalProvider>(context);
    final pebbles = provider?.getGratitudePebbles() ?? const <GratitudePebble>[];
    final isToughTrigger = widget.triggeredByMood != null &&
        JournalProvider.isLowOrToughMood(widget.triggeredByMood!);
    final echoAccent = AppColors.echoAdaptive(context);
    final localeCode = l10n.isIndonesian ? 'id' : 'en';
    final countLabel = l10n.tr('msg_2', {
      'pebbles_length': pebbles.length,
      'pebbles_pebbles': pebbles.length == 1
          ? l10n.tr('w4_jar_unit_one')
          : l10n.tr('w4_jar_unit_many'),
    });

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg(context),
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AtmosphericSkyWash.domain(
              tint: AppColors.echo,
              darkTint: AppColors.echoLight,
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                SanctuaryInnerHeader(
                  title: l10n.tr('gratitude_jar'),
                  actions: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: BirdStatusPill(
                        pillKey: const Key('echo_jar_count_pill'),
                        label: countLabel,
                        dotColor: echoAccent,
                        tabular: true,
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      4,
                      16,
                      28 + MediaQuery.viewInsetsOf(context).bottom,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (isToughTrigger) ...[
                          Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: echoAccent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.wb_twilight_rounded,
                                    size: 15,
                                    color: echoAccent,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      l10n.tr('echo_tough_day_pebble_picker'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: echoAccent,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.tr('having_a_heavy_moment_tap_the'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary(context),
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        Semantics(
                          button: true,
                          label: l10n.tr('tap_to_shake_gratitude_jar'),
                          child: GestureDetector(
                            key: const Key('echo_gratitude_jar_tap_target'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _shakeAndPick(),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Column(
                                children: [
                                  AnimatedBuilder(
                                    animation: _shakeController,
                                    builder: (context, _) {
                                      return EchoGratitudeJarVisual(
                                        pebbles: pebbles,
                                        shakeProgress: _shakeController.value,
                                        width: 186,
                                        height: 220,
                                        highlightedPebble: _pickedPebble,
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    pebbles.isEmpty
                                        ? l10n.tr('k_0_pebbles_collected_yet')
                                        : l10n.tr('w4_jar_tap_caption'),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                      fontFeatures: pebbles.isEmpty
                                          ? const [FontFeature.tabularFigures()]
                                          : null,
                                      color: AppColors.textSecondary(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (pebbles.isEmpty)
                          _buildEmptyJarCard(context, l10n, echoAccent)
                        else if (_pickedPebble == null)
                          _buildInitialDrawButton(context, l10n, echoAccent)
                        else
                          _buildDrawnMemoryCard(
                            context,
                            l10n: l10n,
                            pebble: _pickedPebble!,
                            echoAccent: echoAccent,
                            localeCode: localeCode,
                          ),
                        const SizedBox(height: 16),
                        _buildQuickDropBar(context, l10n, echoAccent),
                        if (pebbles.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          Padding(
                            key: const Key('echo_jar_saved_section_header'),
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.grain_rounded,
                                  size: 16,
                                  color: echoAccent,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  l10n.tr('w4_jar_archive_toggle', {
                                    'count': pebbles.length,
                                  }),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    color: AppColors.textPrimary(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          for (var i = 0; i < pebbles.length; i++)
                            _buildSavedPebbleRow(
                              context,
                              pebble: pebbles[i],
                              localeCode: localeCode,
                              showDivider: i < pebbles.length - 1,
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyJarCard(
    BuildContext context,
    AppLocalizations l10n,
    Color echoAccent,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: sanctuarySurfaceDecoration(context, radius: 20),
      child: Column(
        children: [
          Icon(
            Icons.favorite_outline_rounded,
            color: echoAccent,
            size: 28,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.tr('your_jar_is_waiting_for_its'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.tr('w4_jar_empty_sub_inline'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary(context),
              height: 1.45,
            ),
          ),
          if (widget.onCreateReflection != null) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(context).maybePop();
                widget.onCreateReflection!();
              },
              style: FilledButton.styleFrom(
                backgroundColor: echoAccent,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              icon: const Icon(Icons.edit_rounded, size: 17),
              label: Text(
                l10n.tr('add_gratitude_note'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInitialDrawButton(
    BuildContext context,
    AppLocalizations l10n,
    Color echoAccent,
  ) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        key: const Key('echo_jar_draw_first_btn'),
        onPressed: () => _shakeAndPick(),
        style: FilledButton.styleFrom(
          backgroundColor: echoAccent,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        icon: const Icon(Icons.auto_awesome_rounded, size: 18),
        label: Text(
          l10n.tr('shake_pull_a_pebble'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _buildDrawnMemoryCard(
    BuildContext context, {
    required AppLocalizations l10n,
    required GratitudePebble pebble,
    required Color echoAccent,
    required String localeCode,
  }) {
    final card = Container(
      key: const Key('echo_jar_drawn_memory_card'),
      padding: const EdgeInsets.all(18),
      decoration: sanctuarySurfaceDecoration(context, radius: 20),
      child: Column(
        key: ValueKey('${pebble.entryId}_$_pickCount'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Transform.rotate(
                angle: -0.18,
                child: Container(
                  width: 22,
                  height: 15,
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.3, -0.3),
                      colors: [
                        Color.lerp(pebble.color, Colors.white, 0.28)!,
                        pebble.color,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  DateFormat.yMMMd(localeCode).format(pebble.date),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: AppColors.textSecondary(context),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              BirdStatusPill(
                label: _moodLabel(l10n, pebble.mood),
                dotColor: pebble.color,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '“${pebble.note}”',
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary(context),
              height: 1.48,
            ),
          ),
          const SizedBox(height: 12),
          InkWell(
            key: const Key('echo_jar_open_entry_btn'),
            onTap: () => _openPebbleSourceEntry(pebble),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      pebble.entryTitle.isNotEmpty
                          ? pebble.entryTitle
                          : pebble.note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l10n.tr('w4_jar_open_entry'),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: echoAccent,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: echoAccent,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            key: const Key('echo_jar_pick_another_btn'),
            onPressed: () => _shakeAndPick(),
            style: FilledButton.styleFrom(
              backgroundColor: echoAccent,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            icon: const Icon(Icons.auto_awesome_rounded, size: 17),
            label: Text(
              l10n.tr('pick_another_pebble'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (_disableAnimations) return card;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      child: card,
    );
  }

  Widget _buildQuickDropBar(
    BuildContext context,
    AppLocalizations l10n,
    Color echoAccent,
  ) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            key: const Key('echo_jar_drop_input'),
            controller: _dropController,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _dropQuickPebble(),
            decoration: sanctuarySoftInputDecoration(
              context,
              focusColor: echoAccent,
              hintText: l10n.tr('w4_jar_quick_drop_hint'),
              prefixIcon: Icons.favorite_outline_rounded,
              isDense: true,
            ),
          ),
        ),
        const SizedBox(width: 8),
        FilledButton(
          key: const Key('echo_jar_drop_btn'),
          onPressed: _dropQuickPebble,
          style: FilledButton.styleFrom(
            backgroundColor: echoAccent,
            foregroundColor: Colors.white,
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          child: Text(
            l10n.tr('w4_jar_drop_short'),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSavedPebbleRow(
    BuildContext context, {
    required GratitudePebble pebble,
    required String localeCode,
    required bool showDivider,
  }) {
    final subtitle =
        pebble.entryTitle.isNotEmpty && pebble.entryTitle != pebble.note
            ? pebble.entryTitle
            : null;

    return SanctuaryHairlineRow(
      rowKey: Key('echo_jar_pebble_row_${pebble.entryId}'),
      leading: Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: pebble.color,
            shape: BoxShape.circle,
          ),
        ),
      ),
      title: pebble.note,
      subtitle: subtitle,
      trailingValue: DateFormat.MMMd(localeCode).format(pebble.date),
      trailingTabular: true,
      trailing: Icon(
        Icons.chevron_right_rounded,
        size: 18,
        color: AppColors.textMuted(context),
      ),
      dividerIndent: 22,
      showDivider: showDivider,
      onTap: () => _openPebbleSourceEntry(pebble),
    );
  }
}
