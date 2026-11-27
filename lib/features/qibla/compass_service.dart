// lib/features/qibla/compass_service.dart
import 'dart:async';
import 'dart:io';
import 'package:flutter_compass/flutter_compass.dart';
import 'qibla_calculator.dart';

enum CompassAccuracyLevel { high, medium, low, unknown }

class CompassReading {
  /// Heading kompas yang sudah dikoreksi deklinasi menuju True North (0°–360°).
  final double trueHeading;

  /// Heading mentah dari sensor perangkat.
  final double rawHeading;

  final CompassAccuracyLevel accuracyLevel;
  final bool needsCalibration;

  const CompassReading({
    required this.trueHeading,
    required this.rawHeading,
    required this.accuracyLevel,
    required this.needsCalibration,
  });
}

/// Mengelola stream sensor kompas secara hemat baterai:
/// hanya berlangganan saat dipanggil `start()` dan wajib ditutup di `stop()`.
class CompassService {
  StreamSubscription<CompassEvent>? _sub;
  final StreamController<CompassReading> _controller =
      StreamController<CompassReading>.broadcast();

  double _declination = 0.0;
  double? _smoothedRawHeading;
  bool _hasReceivedEvent = false;

  Stream<CompassReading> get stream => _controller.stream;
  bool get hasReceivedEvent => _hasReceivedEvent;

  void updateDeclination(double declination) {
    _declination = declination;
  }

  void start() {
    if (_sub != null) return;
    final events = FlutterCompass.events;
    if (events == null) return;

    _sub = events.listen(
      (event) {
        final heading = event.heading;
        if (heading == null || heading.isNaN) return;

        _hasReceivedEvent = true;
        final normalizedRaw = QiblaCalculator.normalizeAngle(heading);

        // Low-pass filter melingkar agar jarum kompas halus dan tidak loncat di 0°/360°
        if (_smoothedRawHeading == null) {
          _smoothedRawHeading = normalizedRaw;
        } else {
          final diff =
              ((normalizedRaw - _smoothedRawHeading! + 540.0) % 360.0) - 180.0;
          _smoothedRawHeading =
              QiblaCalculator.normalizeAngle(_smoothedRawHeading! + diff * 0.22);
        }

        final correctedTrue = Platform.isAndroid
            ? QiblaCalculator.normalizeAngle(_smoothedRawHeading! + _declination)
            : _smoothedRawHeading!;

        final level = _mapAccuracy(event.accuracy);
        final needsCalib = level == CompassAccuracyLevel.low;

        if (!_controller.isClosed) {
          _controller.add(
            CompassReading(
              trueHeading: correctedTrue,
              rawHeading: _smoothedRawHeading!,
              accuracyLevel: level,
              needsCalibration: needsCalib,
            ),
          );
        }
      },
      onError: (_) {},
    );
  }

  CompassAccuracyLevel _mapAccuracy(double? acc) {
    if (acc == null) return CompassAccuracyLevel.unknown;
    if (Platform.isAndroid) {
      // Android SensorManager: 3 = HIGH, 2 = MEDIUM, 1 = LOW, 0 = UNRELIABLE
      if (acc >= 3) return CompassAccuracyLevel.high;
      if (acc >= 2) return CompassAccuracyLevel.medium;
      return CompassAccuracyLevel.low;
    }
    // iOS: akurasi dalam derajat (semakin kecil semakin akurat)
    if (acc < 0) return CompassAccuracyLevel.low;
    if (acc <= 15) return CompassAccuracyLevel.high;
    if (acc <= 30) return CompassAccuracyLevel.medium;
    return CompassAccuracyLevel.low;
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
  }

  void dispose() {
    stop();
    _controller.close();
  }
}
