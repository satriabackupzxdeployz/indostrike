import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';

import '../models/ar_frame.dart';
import '../models/game_event.dart';
import '../models/room.dart';
import '../models/vec3.dart';

/// Peta sfxId -> file lokal. File yang SAMA ada di tiap HP, jadi event cukup kirim id.
class SfxCatalog {
  const SfxCatalog._();

  static const Map<String, String> files = {
    'sarung_throw': 'sarung_throw.mp3',
    'sarung_hit_buk': 'sarung_hit_buk.mp3',
    'sendal_throw': 'sendal_throw.mp3',
    'sendal_hit_plak': 'sendal_hit_plak.mp3',
    'sendal_headshot': 'sendal_headshot.mp3',
    'galon_throw': 'galon_throw.mp3',
    'galon_explosion': 'galon_explosion.mp3',
    'galon_byur': 'galon_byur.mp3',
    'sapu_lidi_throw': 'sapu_lidi_throw.mp3',
    'sapu_lidi_hit_prak': 'sapu_lidi_hit_prak.mp3',
    'sapu_shotgun_throw': 'sapu_shotgun_throw.mp3',
    'sapu_shotgun_hit': 'sapu_shotgun_hit.mp3',
    'ember_throw': 'ember_throw.mp3',
    'ember_hit_teng': 'ember_hit_teng.mp3',
    'gayung_throw': 'gayung_throw.mp3',
    'gayung_hit_tok': 'gayung_hit_tok.mp3',
    'panci_throw': 'panci_throw.mp3',
    'panci_hit_teng': 'panci_hit_teng.mp3',
    'botol_kecap_throw': 'botol_kecap_throw.mp3',
    'botol_kecap_hit_kraak': 'botol_kecap_hit_kraak.mp3',
    'karet_gelang_throw': 'karet_gelang_throw.mp3',
    'karet_gelang_hit': 'karet_gelang_hit.mp3',
    'bantal_guling_throw': 'bantal_guling_throw.mp3',
    'bantal_guling_hit_puk': 'bantal_guling_hit_puk.mp3',
    'sendal_emas_throw': 'sendal_emas_throw.mp3',
    'sendal_emas_hit': 'sendal_emas_hit.mp3',
    'galon_raksasa_explosion': 'galon_raksasa_explosion.mp3',
    'ulti_emak_throw': 'ulti_emak_throw.mp3',
    'aduh': 'aduh.mp3',
    'aduh_kalah': 'aduh_kalah.mp3',
    'nice_kill': 'nice_kill.mp3',
    'taraaa': 'taraaa.mp3',
    'kalah': 'kalah.mp3',
    'menang': 'menang.mp3',
    'footstep_tuk': 'footstep_tuk.mp3',
    'weapon_switch_klik': 'weapon_switch_klik.mp3',
    'cooldown_ready_ting': 'cooldown_ready_ting.mp3',
    'cooldown_blocked': 'cooldown_blocked.mp3',
    'kill_confetti': 'kill_confetti.mp3',
    'slowmo_in': 'slowmo_in.mp3',
    'slowmo_out': 'slowmo_out.mp3',
    'respawn': 'respawn.mp3',
    'ultimate_ready': 'ultimate_ready.mp3',
    'combo_gila': 'combo_gila.mp3',
    'emak_emak_woy': 'emak_emak_woy.mp3',
    'voice_mama_tolong': 'voice_mama_tolong.mp3',
    'voice_woy_belakang': 'voice_woy_belakang.mp3',
    'ambient_burung': 'ambient_burung.mp3',
    'ambient_angin': 'ambient_angin.mp3',
    'ambient_anak_sekolah': 'ambient_anak_sekolah.mp3',
    'hujan': 'hujan.mp3',
    'heartbeat': 'heartbeat.mp3',
    'drop_box_jatuh': 'drop_box_jatuh.mp3',
    'drop_box_ambil': 'drop_box_ambil.mp3',
    'emote_tobelo': 'emote_tobelo.mp3',
    'emote_ok_gas': 'emote_ok_gas.mp3',
    'emote_sujud': 'emote_sujud.mp3',
    'emote_nangis': 'emote_nangis.mp3',
    'ui_klik': 'ui_klik.mp3',
    'ui_gas': 'ui_gas.mp3',
  };

  static String? fileFor(String id) => files[id];

  static const List<String> voiceShouts = [
    'voice_mama_tolong',
    'voice_woy_belakang',
  ];

  static const List<String> quickShoutLabels = [
    'MAMA! TOLONG!',
    'WOY DI BELAKANG LU!',
  ];
}

class AudioService {
  AudioService({int Function()? serverNow}) : _serverNow = serverNow;

  final int Function()? _serverNow;
  final List<AudioPlayer> _sfxPlayers = List.generate(10, (_) => AudioPlayer());
  final AudioPlayer _ambientPlayer = AudioPlayer();
  final AudioPlayer _musicPlayer = AudioPlayer();
  final Set<String> _missing = {};
  int _cursor = 0;
  bool _muted = false;
  double _sfxVolume = 0.9;
  double _musicVolume = 0.45;
  Vec3 _listener = Vec3.zero;
  Vec3 _listenerRight = const Vec3(1, 0, 0);
  Weather _weather = Weather.cerah;
  bool _disposed = false;

  bool get muted => _muted;
  double get sfxVolume => _sfxVolume;
  double get musicVolume => _musicVolume;

  Future<void> initialize() async {
    for (final player in _sfxPlayers) {
      await player.setReleaseMode(ReleaseMode.release);
    }
    await _ambientPlayer.setReleaseMode(ReleaseMode.loop);
    await _musicPlayer.setReleaseMode(ReleaseMode.loop);
  }

  void updateListener(ArFrame frame) {
    _listener = frame.camera;
    _listenerRight = frame.right;
  }

  void setMuted(bool value) {
    _muted = value;
    if (_muted) {
      unawaited(_ambientPlayer.pause());
      unawaited(_musicPlayer.pause());
    } else {
      unawaited(startAmbient(_weather));
    }
  }

  void setSfxVolume(double value) => _sfxVolume = value.clamp(0, 1).toDouble();

  void setMusicVolume(double value) {
    _musicVolume = value.clamp(0, 1).toDouble();
    unawaited(_musicPlayer.setVolume(_musicVolume));
    unawaited(_ambientPlayer.setVolume(_musicVolume * 0.6));
  }

  double distanceGain(Vec3 position) {
    final distance = _listener.distanceTo(position);
    return (1 / (1 + 0.11 * distance * distance)).clamp(0.04, 1).toDouble();
  }

  double stereoPan(Vec3 position) {
    final toSource = (position - _listener).normalized();
    return toSource.dot(_listenerRight).clamp(-1, 1).toDouble();
  }

  /// Putar file lokal. Posisi opsional: kalau ada, volume + pan dihitung 3D.
  Future<void> play(
    String sfxId, {
    Vec3? position,
    double volume = 1,
    Duration delay = Duration.zero,
  }) async {
    if (_disposed || _muted) return;
    final file = SfxCatalog.fileFor(sfxId);
    if (file == null) return;
    if (_missing.contains(sfxId)) return;

    final player = _sfxPlayers[_cursor++ % _sfxPlayers.length];
    final gain = position == null ? 1.0 : distanceGain(position);
    final pan = position == null ? 0.0 : stereoPan(position);
    final effectiveVolume = (_sfxVolume * volume * gain).clamp(0, 1).toDouble();

    if (delay > Duration.zero) {
      unawaited(Future<void>.delayed(
          delay, () => _start(player, file, effectiveVolume, pan, sfxId)));
    } else {
      await _start(player, file, effectiveVolume, pan, sfxId);
    }
  }

  Future<void> _start(
    AudioPlayer player,
    String file,
    double volume,
    double pan,
    String sfxId,
  ) async {
    if (_disposed || _muted) return;
    try {
      await player.stop();
      await player.setVolume(volume);
      await player.setBalance(pan);
      await player.play(AssetSource('audio/$file'));
    } catch (_) {
      _missing.add(sfxId);
    }
  }

  /// Event sfx dari Firebase: semua HP memutar file lokal yang sama.
  /// Timestamp server dipakai buat kompensasi latency supaya "DUAR!" sinkron.
  Future<void> playFromEvent(GameEvent event) async {
    final sfxId = event.sfxId;
    if (sfxId.isEmpty) return;
    final explicitDelay = (event.payload['delayMs'] as num?)?.toInt();
    var delayMs = explicitDelay ?? 0;
    final now = _serverNow?.call();
    if (explicitDelay == null && now != null && event.timestamp != null) {
      delayMs = (event.timestamp! + 60) - now;
    }
    await play(
      sfxId,
      position: Vec3.tryFrom(event.payload['position']),
      volume: event.volume,
      delay: Duration(milliseconds: math.max(0, math.min(delayMs, 500))),
    );
  }

  Future<void> startAmbient(Weather weather) async {
    _weather = weather;
    if (_muted || _disposed) return;
    final track = switch (weather) {
      Weather.hujan => 'hujan.mp3',
      Weather.panas => 'ambient_angin.mp3',
      Weather.cerah => 'ambient_burung.mp3',
    };
    await _ambientPlayer.setVolume(_musicVolume * 0.6);
    await _ambientPlayer.play(AssetSource('audio/$track'));
    unawaited(_musicPlayer.setVolume(_musicVolume * 0.35));
    await _musicPlayer.play(AssetSource('audio/ambient_anak_sekolah.mp3'));
  }

  Future<void> setLowHpHeartbeat(bool active) async {
    if (active && !_muted) {
      await _musicPlayer.setReleaseMode(ReleaseMode.loop);
      await _musicPlayer.setVolume(_musicVolume);
      await _musicPlayer.play(AssetSource('audio/heartbeat.mp3'));
    } else {
      await startAmbient(_weather);
    }
  }

  void dispose() {
    _disposed = true;
    for (final player in _sfxPlayers) {
      unawaited(player.dispose());
    }
    unawaited(_ambientPlayer.dispose());
    unawaited(_musicPlayer.dispose());
  }
}
