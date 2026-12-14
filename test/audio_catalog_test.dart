import 'package:flutter_test/flutter_test.dart';
import 'package:indo_strike/game/weapons/weapon_catalog.dart';
import 'package:indo_strike/services/audio_service.dart';

void main() {
  test('setiap SFX senjata punya file lokal', () {
    for (final weapon in WeaponCatalog.all) {
      expect(SfxCatalog.fileFor(weapon.throwSfxId), isNotNull,
          reason: weapon.id);
      expect(SfxCatalog.fileFor(weapon.hitSfxId), isNotNull, reason: weapon.id);
    }
  });

  test('katalog SFX lengkap untuk semua aksi', () {
    const needed = [
      'footstep_tuk',
      'weapon_switch_klik',
      'cooldown_ready_ting',
      'nice_kill',
      'aduh_kalah',
      'taraaa',
      'emak_emak_woy',
      'ambient_burung',
      'ambient_angin',
      'ambient_anak_sekolah',
      'hujan',
      'heartbeat',
      'voice_mama_tolong',
      'voice_woy_belakang',
      'slowmo_in',
      'slowmo_out',
      'kill_confetti',
      'drop_box_jatuh',
    ];
    for (final id in needed) {
      expect(SfxCatalog.fileFor(id), isNotNull, reason: id);
    }
    expect(SfxCatalog.voiceShouts.length, 2);
  });

  test('nama file unik dan ber-ekstensi mp3', () {
    final files = SfxCatalog.files.values.toList();
    expect(files.toSet().length, files.length);
    expect(files.every((file) => file.endsWith('.mp3')), isTrue);
  });
}
