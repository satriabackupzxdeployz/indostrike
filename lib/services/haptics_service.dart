import 'package:vibration/vibration.dart';

class HapticsService {
  const HapticsService();

  Future<void> smallHit() async {
    if (await _can()) await Vibration.vibrate(duration: 200);
  }

  Future<void> bigHit() async {
    if (await _can()) await Vibration.vibrate(duration: 500, amplitude: 220);
  }

  Future<void> kill() async {
    if (await _can()) {
      await Vibration.vibrate(
          pattern: [0, 60, 40, 60, 40, 120],
          intensities: [0, 120, 0, 180, 0, 240]);
    }
  }

  Future<void> uiTap() async {
    if (await _can()) await Vibration.vibrate(duration: 25);
  }

  Future<bool> _can() async => await Vibration.hasVibrator();
}
