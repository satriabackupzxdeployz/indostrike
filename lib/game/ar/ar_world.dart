import 'dart:ui' show Offset, Size;

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../models/ar_frame.dart';
import '../../models/drop_box.dart';
import '../../models/player.dart';
import '../../models/projectile_state.dart';
import '../../models/room.dart';
import '../../models/vec3.dart';
import 'ar_anchor.dart';

class EnemyBillboard {
  const EnemyBillboard({
    required this.player,
    required this.screen,
    required this.scale,
    required this.distance,
  });

  final Player player;
  final Offset? screen;
  final double scale;
  final double distance;
}

/// Mengubah state game menjadi anchor 3D + billboard 2D yang menempel di kepala musuh.
class ArWorld {
  const ArWorld();

  List<ArAnchor> buildAnchors({
    required List<Player> players,
    required String localPlayerId,
    required List<ProjectileState> projectiles,
    required List<DropBox> dropBoxes,
    required int nowMs,
    GameMode mode = GameMode.ffa,
  }) {
    final anchors = <ArAnchor>[];

    for (final player in players) {
      if (player.id == localPlayerId || !player.isAlive) continue;
      final color = Formatters.colorFromHex(player.avatarColor);
      anchors.add(
        ArAnchor(
          id: 'player_${player.id}',
          kind: ArAnchorKind.player,
          position: player.position,
          shape: 'player',
          color: [color.r, color.g, color.b, 1],
          scale: 1,
          yaw: player.yaw,
        ),
      );
    }

    for (final projectile in projectiles) {
      anchors.add(
        ArAnchor(
          id: 'proj_${projectile.id}',
          kind: ArAnchorKind.projectile,
          position: projectile.position,
          shape: projectile.weapon.shape,
          color: projectile.weapon.color,
          scale: projectile.weapon.scale,
          yaw: projectile.age * 6,
        ),
      );
    }

    for (final box in dropBoxes) {
      final age = ((nowMs - box.spawnedAt) / 1000).clamp(0, 2).toDouble();
      final fallY = (box.position.y - age * 1.55).clamp(0.18, 20).toDouble();
      anchors.add(
        ArAnchor(
          id: 'box_${box.id}',
          kind: ArAnchorKind.dropBox,
          position: box.position.withY(fallY),
          shape: 'kotak',
          color: const [1, 0.79, 0.10, 1],
          scale: 1,
        ),
      );
    }

    if (mode == GameMode.captureGalon) {
      anchors.add(const ArAnchor(
        id: 'base_merah',
        kind: ArAnchorKind.prop,
        position: Vec3(-5, 0.22, 0),
        shape: 'galon',
        color: [0.90, 0.15, 0.15, 1],
        scale: 1,
      ));
      anchors.add(const ArAnchor(
        id: 'base_biru',
        kind: ArAnchorKind.prop,
        position: Vec3(5, 0.22, 0),
        shape: 'galon',
        color: [0.12, 0.35, 0.90, 1],
        scale: 1,
      ));
    }

    return anchors;
  }

  List<EnemyBillboard> billboards({
    required ArFrame frame,
    required Size size,
    required List<Player> players,
    required String localPlayerId,
  }) {
    final result = <EnemyBillboard>[];
    for (final player in players) {
      if (player.id == localPlayerId || !player.isAlive) continue;
      final head = Vec3(
        player.position.x,
        player.position.y + AppConstants.headHeight + 0.25,
        player.position.z,
      );
      final screen = frame.project(head, size);
      result.add(EnemyBillboard(
        player: player,
        screen: screen,
        scale: frame.billboardScale(head),
        distance: frame.distanceTo(head),
      ));
    }
    return result;
  }
}
