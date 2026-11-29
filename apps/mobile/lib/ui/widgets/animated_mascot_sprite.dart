import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../screens/nest/treehouse_painters.dart';

/// Instantaneous horizontal pacing transform computed for a bird in Treehouse
/// Scene mode.
typedef BirdPacingState = ({
  double dx,
  double stepBobDy,
  bool flipX,
  bool isWalking,
});

/// Dedicated 6-pose sprite pack for a bird in `assets/mascots/sprites/<bird>/`.
@immutable
class BirdPoseSet {
  final String birdId;
  final String walk1;
  final String walk2;
  final String blink;
  final String sleep;
  final String activity;
  final String greet;

  const BirdPoseSet({
    required this.birdId,
    required this.walk1,
    required this.walk2,
    required this.blink,
    required this.sleep,
    required this.activity,
    required this.greet,
  });

  factory BirdPoseSet.forBird(String birdId) {
    final id = birdId.trim().toLowerCase();
    return BirdPoseSet(
      birdId: id,
      walk1: 'assets/mascots/sprites/$id/walk_1.png',
      walk2: 'assets/mascots/sprites/$id/walk_2.png',
      blink: 'assets/mascots/sprites/$id/blink.png',
      sleep: 'assets/mascots/sprites/$id/sleep.png',
      activity: 'assets/mascots/sprites/$id/activity.png',
      greet: 'assets/mascots/sprites/$id/greet.png',
    );
  }
}

/// Resolves whether a bird is currently resting in `sleep.png` with floating
/// `zZz` particles according to circadian hours (with Echo's nocturnal owl twist).
class CircadianSleepResolver {
  const CircadianSleepResolver._();

  /// - **Echo (Wise Owl):** Stays awake stargazing at night and takes a cozy
  ///   daytime nap (`13:00–16:00` or when `Day` lighting preview is active).
  /// - **Roo, Scout, Seren, Pippin, Twill:** Rest during late night
  ///   (`23:00–05:00` or when `Night` lighting preview is active).
  static bool isSleeping({
    required String birdId,
    required DateTime now,
    TreehouseDayPhase? phaseOverride,
  }) {
    final id = birdId.trim().toLowerCase();
    if (id == 'echo') {
      if (phaseOverride != null) {
        return phaseOverride == TreehouseDayPhase.day;
      }
      return now.hour >= 13 && now.hour < 16;
    }

    if (phaseOverride != null) {
      return phaseOverride == TreehouseDayPhase.night;
    }
    return now.hour >= 23 || now.hour < 5;
  }
}

/// Reusable living mascot sprite widget for both the Illustrated Treehouse
/// Scene and the 2×3 Bird Rooms Grid (also exported as [LivingMascotSprite]).
///
/// Features:
/// - **Organic Idle Motion:** Driven by a shared parent [ambientAnimation]
///   (`0.0 -> 1.0`, seamless 12s integer harmonics) so all birds share one ticker:
///   - Gentle breathing (`1.00 -> 1.032` anchored at `Alignment.bottomCenter`).
///   - Subtle micro-sway (`±0.018 rad` anchored at `Alignment.bottomCenter`).
///   - Per-bird [phaseOffset] staggering so companions never move in lockstep.
/// - **Calm Staggered Pose Switching:** Slowly alternates between live-state
///   [spriteAsset] and [poseSet].`activity` (or [blinkFrames]/[flutterFrames])
///   every **`7–11s`** using a smooth **`400ms`** `AnimatedSwitcher` fade.
/// - **Natural Blinking:** Flashes `blink.png` for **`150ms`** every **`4–7s`**
///   while idle or in `activity.png` (paused while sleeping or walking).
/// - **Left–Right Walking & Pacing (Treehouse View Only):** Smoothly walks
///   within safe room floor bounds (`Transform.translate` + `Transform.flip`),
///   alternating `walk_1.png` and `walk_2.png` every **`~380ms`**.
/// - **Circadian Sleep Schedule:** Renders `sleep.png` with soft rising `zZz`
///   particles and disables walking when [isSleeping] is true.
/// - **Tap Greeting Reaction:** Flashes `greet.png` with a springy hop + light
///   haptic feedback before invoking [onTap] to open that Bird's House.
/// - **Graceful Fallback & Reduced Motion:** Falls back to [spriteAsset] if any
///   pose file is missing, and respects `MediaQuery.maybeDisableAnimationsOf`.
class AnimatedMascotSprite extends StatefulWidget {
  final String spriteAsset;
  final double size;
  final Color accentColor;
  final IconData fallbackIcon;

  /// Shared looping `0.0 -> 1.0` animation controller owned by the parent view.
  final Animation<double> ambientAnimation;

  /// Stagger offset in radians (`0.0 .. 2π`) to desynchronize birds organically.
  final double phaseOffset;

  /// Optional callback fired after the springy tap hop completes.
  final VoidCallback? onTap;

  /// Dedicated 6-pose sprite pack (`walk_1`, `walk_2`, `blink`, `sleep`,
  /// `activity`, `greet`). When provided, drives natural blinking, walking
  /// footsteps, circadian sleep, and tap greeting reactions automatically.
  final BirdPoseSet? poseSet;

  /// Whether this bird is currently in its circadian sleep window (`sleep.png`
  /// + floating `zZz` particles, walking disabled).
  final bool isSleeping;

  /// Optional secondary calm pose assets cycled gently with [spriteAsset].
  final List<String>? blinkFrames;

  /// Optional expressive alternate pose assets cycled gently with [spriteAsset].
  final List<String>? flutterFrames;

  /// Calm per-bird pose-switching interval (recommended staggered `7–11s`).
  final Duration poseSwitchInterval;

  /// Smooth cross-fade duration for `AnimatedSwitcher` pose swaps (`400ms`).
  final Duration poseTransitionDuration;

  /// Enables gentle horizontal left-right room pacing (Treehouse Scene mode).
  final bool enableRoomPacing;

  /// Maximum safe horizontal pacing distance (in logical pixels) left of anchor.
  final double pacingRangeLeft;

  /// Maximum safe horizontal pacing distance (in logical pixels) right of anchor.
  final double pacingRangeRight;

  /// Whether to render a soft subtle accent halo behind the transparent sprite.
  final bool showSubtleHalo;

  const AnimatedMascotSprite({
    super.key,
    required this.spriteAsset,
    required this.size,
    required this.accentColor,
    required this.fallbackIcon,
    required this.ambientAnimation,
    this.phaseOffset = 0.0,
    this.onTap,
    this.poseSet,
    this.isSleeping = false,
    this.blinkFrames,
    this.flutterFrames,
    this.poseSwitchInterval = const Duration(milliseconds: 9000),
    this.poseTransitionDuration = const Duration(milliseconds: 400),
    this.enableRoomPacing = false,
    this.pacingRangeLeft = 0.0,
    this.pacingRangeRight = 0.0,
    this.showSubtleHalo = false,
  });

  /// Builds the deduplicated calm pose sequence anchored on [spriteAsset] so
  /// each bird returns gracefully to its primary reactive pose between visits
  /// to `activity.png` / alternate poses.
  List<String> buildPoseSequence() {
    final alternates = <String>[];
    void addSingle(String? asset) {
      if (asset != null &&
          asset.isNotEmpty &&
          asset != spriteAsset &&
          !alternates.contains(asset)) {
        alternates.add(asset);
      }
    }

    if (poseSet != null) {
      addSingle(poseSet!.activity);
    } else {
      if (blinkFrames != null) {
        for (final a in blinkFrames!) {
          addSingle(a);
        }
      }
      if (flutterFrames != null) {
        for (final a in flutterFrames!) {
          addSingle(a);
        }
      }
    }
    if (alternates.isEmpty) return <String>[spriteAsset];

    final seq = <String>[];
    for (final alt in alternates) {
      seq.add(spriteAsset);
      seq.add(alt);
    }
    return seq;
  }

  /// Resolves the active sprite asset for a given normalized progress
  /// [ambientT] (`0.0..1.0`) for deterministic unit/widget tests.
  String resolveActiveFrameAsset(
    double ambientT, {
    bool disableAnimations = false,
  }) {
    if (isSleeping && poseSet != null) {
      return poseSet!.sleep;
    }
    if (disableAnimations) return spriteAsset;
    final sequence = buildPoseSequence();
    if (sequence.length <= 1) return spriteAsset;
    final shifted = (ambientT + phaseOffset / (2 * math.pi)) % 1.0;
    final idx =
        (shifted * sequence.length).floor().clamp(0, sequence.length - 1);
    return sequence[idx];
  }

  /// Resolves alternating `walk_1.png` / `walk_2.png` frame every ~380ms
  /// across the shared 12-second harmonic loop.
  static String resolveWalkFrame(double ambientT, BirdPoseSet poseSet) {
    final elapsedMs = (ambientT * 12000.0).floor();
    final stepIndex = (elapsedMs ~/ 380);
    return stepIndex.isEven ? poseSet.walk1 : poseSet.walk2;
  }

  /// Computes gentle, organic left-right room pacing with natural idle pauses
  /// (~52% paused, ~48% strolling), smooth ease-in-out movement, subtle walk
  /// step bob, and horizontal direction flip (`flipX`).
  ///
  /// Seamless at `ambientT = 0.0 == 1.0` across the shared 12-second loop.
  static BirdPacingState computePacingState(
    double ambientT, {
    required double phaseOffset,
    required double rangeLeft,
    required double rangeRight,
    bool disableAnimations = false,
    bool isSleeping = false,
  }) {
    final safeLeft = math.max(0.0, rangeLeft);
    final safeRight = math.max(0.0, rangeRight);
    if (disableAnimations || isSleeping || (safeLeft + safeRight) < 2.0) {
      return (dx: 0.0, stepBobDy: 0.0, flipX: false, isWalking: false);
    }

    final u = (ambientT + phaseOffset / (2 * math.pi)) % 1.0;

    // 4-phase seamless stroll loop:
    // [0.00, 0.24): Calm idle pause on left side (facing right)
    // [0.24, 0.48): Gentle stroll left -> right (facing right)
    // [0.48, 0.74): Calm idle pause on right side (facing left/resting)
    // [0.74, 0.98): Gentle stroll right -> left (facing left, flipX = true)
    // [0.98, 1.00): Settle smoothly into left idle pause
    if (u < 0.24) {
      return (dx: -safeLeft, stepBobDy: 0.0, flipX: false, isWalking: false);
    }
    if (u < 0.48) {
      final p = (u - 0.24) / 0.24;
      final eased = 0.5 - 0.5 * math.cos(p * math.pi);
      final dx = -safeLeft + (safeLeft + safeRight) * eased;
      final envelope = math.sin(p * math.pi);
      final stepBobDy = -math.sin(p * math.pi * 6).abs() * 2.2 * envelope;
      return (dx: dx, stepBobDy: stepBobDy, flipX: false, isWalking: true);
    }
    if (u < 0.74) {
      return (dx: safeRight, stepBobDy: 0.0, flipX: true, isWalking: false);
    }
    if (u < 0.98) {
      final p = (u - 0.74) / 0.24;
      final eased = 0.5 - 0.5 * math.cos(p * math.pi);
      final dx = safeRight - (safeLeft + safeRight) * eased;
      final envelope = math.sin(p * math.pi);
      final stepBobDy = -math.sin(p * math.pi * 6).abs() * 2.2 * envelope;
      return (dx: dx, stepBobDy: stepBobDy, flipX: true, isWalking: true);
    }
    return (dx: -safeLeft, stepBobDy: 0.0, flipX: false, isWalking: false);
  }

  @override
  State<AnimatedMascotSprite> createState() => AnimatedMascotSpriteState();
}

/// Alias matching the Phase 1.5 design specification (`LivingMascotSprite`).
typedef LivingMascotSprite = AnimatedMascotSprite;
typedef LivingMascotSpriteState = AnimatedMascotSpriteState;

class AnimatedMascotSpriteState extends State<AnimatedMascotSprite>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hopController;
  Timer? _poseTimer;
  Timer? _blinkTimer;
  Timer? _blinkEndTimer;
  List<String> _poseSequence = const <String>[];
  int _poseIndex = 0;
  bool _isHopping = false;
  bool _isGreeting = false;
  bool _isBlinking = false;
  bool _tickersEnabled = true;
  bool _disableAnimations = false;

  /// Exposes the currently displayed idle/state pose asset path (for tests).
  String get currentPoseAsset {
    if (_isGreeting && widget.poseSet != null) {
      return widget.poseSet!.greet;
    }
    if (widget.isSleeping && widget.poseSet != null) {
      return widget.poseSet!.sleep;
    }
    if (_isBlinking && widget.poseSet != null) {
      return widget.poseSet!.blink;
    }
    if (_disableAnimations || _poseSequence.isEmpty) {
      return widget.spriteAsset;
    }
    return _poseSequence[_poseIndex % _poseSequence.length];
  }

  @override
  void initState() {
    super.initState();
    _hopController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 210),
    );
    _poseSequence = widget.buildPoseSequence();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final tickersEnabled = TickerMode.valuesOf(context).enabled;
    final changed = disableAnimations != _disableAnimations ||
        tickersEnabled != _tickersEnabled;
    _disableAnimations = disableAnimations;
    _tickersEnabled = tickersEnabled;
    if (changed || _poseTimer == null) {
      _syncPoseTimer();
      _syncBlinkTimer();
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedMascotSprite oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextSequence = widget.buildPoseSequence();
    final spriteChanged = widget.spriteAsset != oldWidget.spriteAsset;
    final sleepChanged = widget.isSleeping != oldWidget.isSleeping;
    final poseSetChanged = widget.poseSet?.birdId != oldWidget.poseSet?.birdId;
    final framesChanged = nextSequence.length != _poseSequence.length ||
        !_listEquals(nextSequence, _poseSequence);

    if (spriteChanged || framesChanged) {
      _poseSequence = nextSequence;
      if (spriteChanged) {
        _poseIndex = 0;
      } else if (_poseSequence.isNotEmpty) {
        _poseIndex = _poseIndex % _poseSequence.length;
      }
    }

    if (spriteChanged ||
        sleepChanged ||
        poseSetChanged ||
        framesChanged ||
        widget.poseSwitchInterval != oldWidget.poseSwitchInterval ||
        widget.phaseOffset != oldWidget.phaseOffset) {
      if (widget.isSleeping && _isBlinking) {
        _isBlinking = false;
      }
      _syncPoseTimer(restart: true);
      _syncBlinkTimer(restart: true);
    }
  }

  bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _syncPoseTimer({bool restart = false}) {
    final shouldCycle = _tickersEnabled &&
        !_disableAnimations &&
        !widget.isSleeping &&
        _poseSequence.length > 1;
    if (!shouldCycle) {
      _poseTimer?.cancel();
      _poseTimer = null;
      return;
    }

    if (_poseTimer != null && !restart) return;
    _poseTimer?.cancel();

    final intervalMs = widget.poseSwitchInterval.inMilliseconds.clamp(
      7000,
      11500,
    );
    final staggerFraction =
        ((widget.phaseOffset % (2 * math.pi)) / (2 * math.pi)).clamp(0.0, 0.95);
    final initialDelayMs =
        (intervalMs * (0.45 + 0.55 * staggerFraction)).round();

    _poseTimer = Timer(Duration(milliseconds: initialDelayMs), () {
      if (!mounted || !_tickersEnabled || _disableAnimations) return;
      _advancePose();
      _poseTimer = Timer.periodic(
        Duration(milliseconds: intervalMs),
        (_) => _advancePose(),
      );
    });
  }

  void _syncBlinkTimer({bool restart = false}) {
    final shouldBlink = _tickersEnabled &&
        !_disableAnimations &&
        !widget.isSleeping &&
        widget.poseSet != null;
    if (!shouldBlink) {
      _blinkTimer?.cancel();
      _blinkTimer = null;
      _blinkEndTimer?.cancel();
      _blinkEndTimer = null;
      if (_isBlinking && mounted) {
        setState(() => _isBlinking = false);
      }
      return;
    }

    if (_blinkTimer != null && !restart) return;
    _blinkTimer?.cancel();
    _blinkEndTimer?.cancel();

    // Natural staggered 4.2–6.8s blink cadence per bird
    final staggerFraction =
        ((widget.phaseOffset % (2 * math.pi)) / (2 * math.pi)).clamp(0.0, 1.0);
    final blinkIntervalMs = (4200 + staggerFraction * 2600).round();

    _blinkTimer = Timer.periodic(
      Duration(milliseconds: blinkIntervalMs),
      (_) {
        if (!mounted ||
            !_tickersEnabled ||
            _disableAnimations ||
            widget.isSleeping ||
            _isGreeting) {
          return;
        }
        setState(() => _isBlinking = true);
        _blinkEndTimer?.cancel();
        _blinkEndTimer = Timer(const Duration(milliseconds: 150), () {
          if (mounted && _isBlinking) {
            setState(() => _isBlinking = false);
          }
        });
      },
    );
  }

  void _advancePose() {
    if (!mounted || !_tickersEnabled || _disableAnimations || widget.isSleeping) {
      return;
    }
    if (_poseSequence.length <= 1) return;
    setState(() {
      _poseIndex = (_poseIndex + 1) % _poseSequence.length;
    });
  }

  @override
  void dispose() {
    _poseTimer?.cancel();
    _blinkTimer?.cancel();
    _blinkEndTimer?.cancel();
    _hopController.dispose();
    super.dispose();
  }

  /// Flashes `greet.png`, plays the springy hop bounce (unless reduced motion
  /// is enabled), triggers light haptic feedback, and then fires
  /// [overrideCallback] or `widget.onTap`.
  Future<void> triggerHopAndTap([VoidCallback? overrideCallback]) async {
    final callback = overrideCallback ?? widget.onTap;
    if (callback == null || _isHopping) return;

    HapticFeedback.lightImpact();
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations || !TickerMode.valuesOf(context).enabled) {
      callback();
      return;
    }

    _isHopping = true;
    if (widget.poseSet != null && mounted) {
      setState(() => _isGreeting = true);
    }
    try {
      await _hopController.forward(from: 0.0);
    } catch (_) {
      // Safe if widget unmounts mid-hop
    } finally {
      _isHopping = false;
    }
    if (mounted) {
      _hopController.value = 0.0;
      if (_isGreeting) {
        setState(() => _isGreeting = false);
      }
      callback();
    }
  }

  Widget _buildFallbackCircle() {
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: widget.accentColor.withValues(alpha: 0.25),
      ),
      child: Icon(
        widget.fallbackIcon,
        color: Colors.white,
        size: widget.size * 0.52,
      ),
    );
  }

  Widget _buildSpriteImage(String assetPath) {
    final image = Image.asset(
      assetPath,
      width: widget.size,
      height: widget.size,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) {
        if (assetPath != widget.spriteAsset) {
          return Image.asset(
            widget.spriteAsset,
            width: widget.size,
            height: widget.size,
            fit: BoxFit.contain,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => _buildFallbackCircle(),
          );
        }
        return _buildFallbackCircle();
      },
    );

    if (!widget.showSubtleHalo) return image;

    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            widget.accentColor.withValues(alpha: 0.24),
            widget.accentColor.withValues(alpha: 0.05),
            Colors.transparent,
          ],
          stops: const [0.0, 0.62, 1.0],
        ),
      ),
      child: image,
    );
  }

  Widget _buildSleepZzzParticles(double ambientT) {
    // 3 staggered rising soft 'z' / 'Z' / 'z' glyphs drifting gently above head
    const glyphs = ['z', 'Z', 'z'];
    return IgnorePointer(
      child: SizedBox(
        key: const ValueKey('living_mascot_zzz_particles'),
        width: widget.size,
        height: widget.size,
        child: Stack(
          clipBehavior: Clip.none,
          children: List.generate(3, (i) {
            final u = (ambientT * 2.0 + i * 0.33 + widget.phaseOffset * 0.1) % 1.0;
            final dy = -4.0 - u * (widget.size * 0.34);
            final dx = widget.size * 0.62 + math.sin(u * math.pi * 2) * 4.5 + i * 3.0;
            final opacity = math.sin(u * math.pi).clamp(0.0, 1.0) * 0.85;
            final fontSize = 9.0 + i * 1.6;
            return Positioned(
              left: dx,
              top: dy,
              child: Opacity(
                opacity: opacity,
                child: Text(
                  glyphs[i],
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    shadows: const [
                      Shadow(
                        color: Colors.black54,
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final activeAsset = currentPoseAsset;
    final instantPose = _isBlinking || _isGreeting || disableAnimations;

    final spriteSwitcher = AnimatedSwitcher(
      duration: instantPose ? Duration.zero : widget.poseTransitionDuration,
      switchInCurve: Curves.easeInOut,
      switchOutCurve: Curves.easeInOut,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.center,
        children: [
          ...previousChildren,
          ?currentChild,
        ],
      ),
      child: KeyedSubtree(
        key: ValueKey<String>(activeAsset),
        child: _buildSpriteImage(activeAsset),
      ),
    );

    final animatedVisual = RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([widget.ambientAnimation, _hopController]),
        child: spriteSwitcher,
        builder: (context, child) {
          final idleWidget = child!;

          if (disableAnimations) {
            return idleWidget;
          }

          final t = widget.ambientAnimation.value;
          // Seamless breathing: 3 cycles / 12s (slower gentle breath when sleeping)
          final breathAmp = widget.isSleeping ? 0.022 : 0.032;
          final breathWave =
              0.5 - 0.5 * math.cos(t * 2 * math.pi * 3 + widget.phaseOffset);
          final breathScale = 1.0 + breathAmp * breathWave;

          // Subtle micro-sway (halved when sleeping)
          final swayAmp = widget.isSleeping ? 0.008 : 0.018;
          final swayAngle =
              math.sin(t * 2 * math.pi * 2 + widget.phaseOffset * 1.37) *
                  swayAmp;

          // Gentle horizontal room pacing (Treehouse View only, disabled when sleeping)
          final pacing = widget.enableRoomPacing && !widget.isSleeping
              ? AnimatedMascotSprite.computePacingState(
                  t,
                  phaseOffset: widget.phaseOffset,
                  rangeLeft: widget.pacingRangeLeft,
                  rangeRight: widget.pacingRangeRight,
                  disableAnimations: disableAnimations,
                  isSleeping: widget.isSleeping,
                )
              : (dx: 0.0, stepBobDy: 0.0, flipX: false, isWalking: false);

          // Alternate walk_1.png / walk_2.png every ~380ms while strolling
          final Widget frameWidget;
          if (pacing.isWalking &&
              !_isGreeting &&
              widget.poseSet != null) {
            final walkAsset =
                AnimatedMascotSprite.resolveWalkFrame(t, widget.poseSet!);
            frameWidget = _buildSpriteImage(walkAsset);
          } else {
            frameWidget = idleWidget;
          }

          // Springy tap hop arc: quick squash -> upward hop -> crisp settle
          final hopT = _hopController.value;
          double hopDy = 0.0;
          double hopScaleX = 1.0;
          double hopScaleY = 1.0;
          if (hopT > 0.0) {
            if (hopT < 0.22) {
              final u = hopT / 0.22;
              hopScaleY = 1.0 - 0.10 * u;
              hopScaleX = 1.0 + 0.07 * u;
            } else {
              final u = (hopT - 0.22) / 0.78;
              final arc = math.sin(u * math.pi);
              hopDy = -arc * (widget.size * 0.20);
              hopScaleY = 1.0 + 0.09 * arc;
              hopScaleX = 1.0 - 0.04 * arc;
            }
          }

          Widget transformed = Transform.scale(
            alignment: Alignment.bottomCenter,
            scaleX: breathScale * hopScaleX,
            scaleY: breathScale * hopScaleY,
            child: frameWidget,
          );

          if (pacing.flipX) {
            transformed = Transform.flip(
              flipX: true,
              child: transformed,
            );
          }

          Widget positioned = Transform.translate(
            offset: Offset(pacing.dx, hopDy + pacing.stepBobDy),
            child: Transform.rotate(
              alignment: Alignment.bottomCenter,
              angle: swayAngle,
              child: transformed,
            ),
          );

          if (widget.isSleeping) {
            return Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                positioned,
                _buildSleepZzzParticles(t),
              ],
            );
          }
          return positioned;
        },
      ),
    );

    if (widget.onTap == null) {
      return animatedVisual;
    }

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => triggerHopAndTap(),
      child: animatedVisual,
    );
  }
}
