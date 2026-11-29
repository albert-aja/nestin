import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Normalized tilt sample (`x` and `y` in `[-1.0, 1.0]`) driving subtle
/// multi-plane gyroscope/gravity parallax inside `NestTreehouseSceneView`.
class TreehouseTiltSample {
  final double x;
  final double y;

  const TreehouseTiltSample(this.x, this.y);

  static const TreehouseTiltSample zero = TreehouseTiltSample(0.0, 0.0);

  TreehouseTiltSample clamped() => TreehouseTiltSample(
        x.clamp(-1.0, 1.0).toDouble(),
        y.clamp(-1.0, 1.0).toDouble(),
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TreehouseTiltSample && x == other.x && y == other.y;

  @override
  int get hashCode => Object.hash(x, y);
}

/// Lightweight native tilt/gyroscope event stream bridge (`com.nestin.app/treehouse_gyro`).
///
/// Falls back silently to an empty stream when running on desktop, web, or unit
/// tests where the platform sensor channel is unavailable.
class TreehouseParallaxService {
  const TreehouseParallaxService._();

  static const EventChannel _gyroChannel =
      EventChannel('com.nestin.app/treehouse_gyro');

  /// Optional test hook allowing widget/unit tests to inject deterministic
  /// tilt samples without requiring a physical gyroscope.
  static Stream<TreehouseTiltSample>? debugTiltStreamOverride;

  /// Broadcasts normalized [TreehouseTiltSample] updates while subscribed.
  /// Unsubscribing automatically stops the native Android sensor listener.
  static Stream<TreehouseTiltSample> tiltStream() {
    if (debugTiltStreamOverride != null) {
      return debugTiltStreamOverride!;
    }
    if (kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android ||
        Platform.environment.containsKey('FLUTTER_TEST')) {
      return const Stream<TreehouseTiltSample>.empty();
    }
    try {
      return _gyroChannel.receiveBroadcastStream().transform(
            StreamTransformer<dynamic, TreehouseTiltSample>.fromHandlers(
              handleData: (dynamic event, EventSink<TreehouseTiltSample> sink) {
                if (event is List && event.length >= 2) {
                  final rawX = (event[0] as num?)?.toDouble();
                  final rawY = (event[1] as num?)?.toDouble();
                  if (rawX != null &&
                      rawY != null &&
                      rawX.isFinite &&
                      rawY.isFinite) {
                    sink.add(TreehouseTiltSample(rawX, rawY).clamped());
                  }
                }
              },
              handleError: (_, _, _) {
                // Gracefully ignore MissingPluginException / unavailable sensors
              },
            ),
          );
    } catch (_) {
      return const Stream<TreehouseTiltSample>.empty();
    }
  }
}
