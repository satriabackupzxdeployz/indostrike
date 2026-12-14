import 'dart:math' as math;

import '../../core/constants.dart';
import '../../models/game_event.dart';
import '../../models/player.dart';
import '../../models/projectile_state.dart';
import '../../models/room.dart';
import '../../models/vec3.dart';
import '../ar/ar_anchor.dart';
import 'weapon_catalog.dart';

class ProjectileImpact {
  const ProjectileImpact({
    required this.projectile,
    required this.position,
    required this.bounced,
    required this.exploded,
  });

  final ProjectileState projectile;
  final Vec3 position;
  final bool bounced;
  final bool exploded;
}

/// Semua HP menjalankan simulasi yang identik dari event throw yang sama.
class ProjectileSimulator {
  ProjectileSimulator();

  final List<ProjectileState> _projectiles = [];
  final math.Random _random = math.Random(7);

  List<ProjectileState> get projectiles => List.unmodifiable(_projectiles);

  void spawnFromEvent(GameEvent event, int serverNowMs) {
    final weapon = WeaponCatalog.byId(event.weaponId);
    if (weapon.id != event.weaponId) return;
    final origin = event.position;
    final direction = event.velocity.normalized();
    final speed = event.velocity.length;
    final count = weapon.projectileCount;
    for (var index = 0; index < count; index++) {
      final spread = weapon.spread;
      final yawOffset = count == 1 ? 0.0 : (index - (count - 1) / 2) * spread;
      final pitchOffset = _random.nextDouble() * spread * 0.4 - spread * 0.2;
      final rotated = Vec3(
        direction.x * math.cos(yawOffset) - direction.z * math.sin(yawOffset),
        direction.y + pitchOffset,
        direction.x * math.sin(yawOffset) + direction.z * math.cos(yawOffset),
      ).normalized();
      _projectiles.add(
        ProjectileState(
          id: count == 1 ? event.projectileId : '${event.projectileId}_$index',
          weapon: weapon,
          ownerId: event.senderId,
          ownerName: event.senderName,
          origin: origin,
          velocity: rotated * speed,
          spawnedAtServerMs: event.timestamp ?? serverNowMs,
          comboMultiplier: event.comboMultiplier,
          targetId: event.targetId,
        ),
      );
    }
  }

  void spawnUltimate(GameEvent event, int serverNowMs, Vec3 origin) {
    const weapon = WeaponCatalog.ultiEmak;
    for (var index = 0; index < 10; index++) {
      final angle = index * (2 * math.pi / 10);
      final velocity = Vec3(
        math.cos(angle) * weapon.speed * 0.7,
        4.5 + _random.nextDouble() * 2.5,
        math.sin(angle) * weapon.speed * 0.7,
      );
      _projectiles.add(
        ProjectileState(
          id: '${event.senderId}_ulti_${event.timestamp}_$index',
          weapon: weapon,
          ownerId: event.senderId,
          ownerName: event.senderName,
          origin: origin,
          velocity: velocity,
          spawnedAtServerMs: event.timestamp ?? serverNowMs,
          comboMultiplier: 1,
        ),
      );
    }
  }

  /// Hanya hitbox pemain LOKAL yang dicek: korban yang melapor damage, bukan penembak.
  List<ProjectileImpact> step(
    double dt, {
    required Player localPlayer,
    required Weather weather,
    required void Function(ProjectileState projectile, bool headshot)
        onLocalHit,
  }) {
    final impacts = <ProjectileImpact>[];
    final feet = localPlayer.position;
    final chest = Vec3(feet.x, feet.y + 0.95, feet.z);
    final head = Vec3(feet.x, feet.y + AppConstants.headshotHeight, feet.z);

    for (final projectile in _projectiles) {
      if (projectile.expired) continue;
      final bounced = projectile.step(dt, slipperiness: weather.slipperiness);
      if (projectile.ownerId != localPlayer.id && localPlayer.isAlive) {
        final headshot = projectile.weapon.headshotDamage != null &&
            projectile.position.distanceTo(head) < 0.28;
        final bodyHit = projectile.position.distanceTo(chest) <
            AppConstants.playerHitRadius;
        final splashHit = projectile.weapon.isExplosive &&
            projectile.exploded &&
            projectile.position.distanceTo(feet) <
                projectile.weapon.splashRadius;
        if (headshot || bodyHit || splashHit) {
          projectile.consumed = true;
          onLocalHit(projectile, headshot);
        }
      }
      if (bounced || projectile.exploded) {
        impacts.add(ProjectileImpact(
          projectile: projectile,
          position: projectile.position,
          bounced: bounced,
          exploded: projectile.exploded,
        ));
      }
    }
    _projectiles.removeWhere((projectile) => projectile.expired);
    return impacts;
  }

  List<ArAnchor> toAnchors() => [
        for (final projectile in _projectiles)
          ArAnchor(
            id: projectile.id,
            kind: ArAnchorKind.projectile,
            position: projectile.position,
            shape: projectile.weapon.shape,
            color: projectile.sceneColor,
            scale: projectile.weapon.scale,
          ),
      ];

  void remove(String id) => _projectiles.removeWhere((p) => p.id == id);

  void clear() => _projectiles.clear();
}
