import '../../models/vec3.dart';
import '../../services/ar_session_service.dart';
import '../../services/firebase_service.dart';

enum CalibrationStep { cariLantai, tapTitik, hadapArah, siap }

/// Semua HP kalibrasi ke TITIK FISIK YANG SAMA (misal: ujung garis lapangan),
/// lalu menghadap arah yang sama. Hasilnya: satu sistem koordinat dunia bersama
/// tanpa Cloud Anchors berbayar. Pose ARCore lokal tiap HP dipetakan ke situ.
class SharedOrigin {
  SharedOrigin(this._ar, this._firebase);

  final ArSessionService _ar;
  final FirebaseService _firebase;
  CalibrationStep step = CalibrationStep.cariLantai;
  Vec3? localPoint;
  double yaw = 0;

  bool get isReady => step == CalibrationStep.siap && localPoint != null;

  Future<bool> tapToAlign({
    required String roomCode,
    required double normalizedX,
    required double normalizedY,
    required double facingYaw,
  }) async {
    final point = await _ar.hitTest(x: normalizedX, y: normalizedY);
    if (point == null) {
      step = CalibrationStep.cariLantai;
      return false;
    }
    localPoint = point;
    yaw = facingYaw;
    step = CalibrationStep.hadapArah;
    await _ar.setSharedOrigin(point, yaw);
    await _ar.setOriginMarkerVisible(true);
    await _firebase.setSharedOrigin(roomCode, point, yaw);
    step = CalibrationStep.siap;
    return true;
  }

  void reset() {
    step = CalibrationStep.cariLantai;
    localPoint = null;
    yaw = 0;
  }
}
