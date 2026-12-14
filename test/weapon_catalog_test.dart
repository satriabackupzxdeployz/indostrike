import 'package:flutter_test/flutter_test.dart';
import 'package:indo_strike/game/weapons/weapon_catalog.dart';

void main() {
  group('WeaponCatalog', () {
    test('angka sesuai spesifikasi game', () {
      expect(WeaponCatalog.sarung.damage, 20);
      expect(WeaponCatalog.sarung.cooldownMs, 800);
      expect(WeaponCatalog.sendal.headshotDamage, 75);
      expect(WeaponCatalog.galon.damage, 70);
      expect(WeaponCatalog.galon.splashDamage, 30);
      expect(WeaponCatalog.galon.cooldownMs, 8000);
      expect(WeaponCatalog.sapuLidi.cooldownMs, 15000);
      expect(WeaponCatalog.sapuShotgun.projectileCount, 5);
      expect(WeaponCatalog.karetGelang.cooldownMs, 300);
      expect(WeaponCatalog.sendalEmas.damage, 200);
    });

    test('semua senjata punya cooldown dan aset suara', () {
      for (final weapon in WeaponCatalog.all) {
        expect(weapon.throwSfxId, isNotEmpty, reason: weapon.id);
        expect(weapon.hitSfxId, isNotEmpty, reason: weapon.id);
        expect(weapon.modelAsset, startsWith('assets/models/'),
            reason: weapon.id);
        if (!weapon.isUltimate) {
          expect(weapon.cooldownMs, greaterThan(0), reason: weapon.id);
        }
      }
    });

    test('skin tidak pernah masuk katalog damage', () {
      expect(WeaponCatalog.byId('sarung_wadimor').id, 'sendal');
      expect(WeaponCatalog.secret.length, 2);
    });
  });
}
