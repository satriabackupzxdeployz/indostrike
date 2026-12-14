import 'package:flutter_test/flutter_test.dart';
import 'package:indo_strike/game/weapons/weapon_catalog.dart';
import 'package:indo_strike/models/projectile_state.dart';
import 'package:indo_strike/models/room.dart';
import 'package:indo_strike/models/vec3.dart';

ProjectileState _projectile(WeaponCatalogDefinition kind) =>
    kind == WeaponCatalogDefinition.galon
        ? ProjectileState(
            id: 'p',
            weapon: WeaponCatalog.galon,
            ownerId: 'p1',
            ownerName: 'Satria',
            origin: const Vec3(0, 1.5, 0),
            velocity: const Vec3(0, 0, -10),
            spawnedAtServerMs: 0,
            comboMultiplier: 1,
          )
        : ProjectileState(
            id: 'p',
            weapon: WeaponCatalog.sendal,
            ownerId: 'p1',
            ownerName: 'Satria',
            origin: const Vec3(0, 1.5, 0),
            velocity: const Vec3(0, 0, -20),
            spawnedAtServerMs: 0,
            comboMultiplier: 1,
          );

enum WeaponCatalogDefinition { galon, sendal }

void main() {
  group('Fisika proyektil', () {
    test('gravitasi menurunkan posisi', () {
      final projectile = _projectile(WeaponCatalogDefinition.sendal);
      final y0 = projectile.currentVelocity.y;
      projectile.step(0.1);
      expect(projectile.currentVelocity.y, lessThan(y0));
      expect(projectile.position.z, lessThan(0));
    });

    test('pantulan membalik arah vertikal', () {
      final projectile = ProjectileState(
        id: 'p',
        weapon: WeaponCatalog.panci,
        ownerId: 'p1',
        ownerName: 'Satria',
        origin: const Vec3(0, 0.25, 0),
        velocity: const Vec3(0, -4, 0),
        spawnedAtServerMs: 0,
        comboMultiplier: 1,
      );
      var bounced = false;
      for (var i = 0; i < 20 && !bounced; i++) {
        bounced = projectile.step(0.016);
      }
      expect(bounced, isTrue);
      expect(projectile.currentVelocity.y, greaterThan(0));
      expect(projectile.position.y, greaterThanOrEqualTo(0));
    });

    test('combo 2x melipatgandakan damage', () {
      final projectile = ProjectileState(
        id: 'p',
        weapon: WeaponCatalog.galon,
        ownerId: 'p1',
        ownerName: 'Satria',
        origin: Vec3.zero,
        velocity: Vec3.zero,
        spawnedAtServerMs: 0,
        comboMultiplier: 2,
      );
      expect(projectile.effectiveDamage, 140);
      expect(projectile.effectiveSplashDamage, 60);
    });

    test('galon meledak saat menyentuh tanah', () {
      final projectile = ProjectileState(
        id: 'p',
        weapon: WeaponCatalog.galon,
        ownerId: 'p1',
        ownerName: 'Satria',
        origin: const Vec3(0, 0.3, 0),
        velocity: const Vec3(0, -3, 0),
        spawnedAtServerMs: 0,
        comboMultiplier: 1,
      );
      for (var i = 0; i < 30 && !projectile.exploded; i++) {
        projectile.step(0.016, slipperiness: Weather.hujan.slipperiness);
      }
      expect(projectile.exploded, isTrue);
    });
  });
}
