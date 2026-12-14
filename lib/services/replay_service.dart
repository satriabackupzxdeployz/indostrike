import '../core/constants.dart';
import '../models/replay_frame.dart';

/// Menyimpan 3 detik pose tiap pemain untuk Kill Cam dari POV pembunuh.
class ReplayService {
  ReplayService();

  final Map<String, List<ReplayFrame>> _byPlayer = {};

  void record(String playerId, ReplayFrame frame) {
    final buffer = _byPlayer.putIfAbsent(playerId, () => <ReplayFrame>[]);
    buffer.add(frame);
    final cutoff = frame.at.subtract(AppConstants.killCamDuration);
    while (buffer.isNotEmpty && buffer.first.at.isBefore(cutoff)) {
      buffer.removeAt(0);
    }
  }

  List<ReplayFrame> killCam(String attackerId) =>
      List<ReplayFrame>.unmodifiable(
          _byPlayer[attackerId] ?? const <ReplayFrame>[]);

  void clear() => _byPlayer.clear();
}
