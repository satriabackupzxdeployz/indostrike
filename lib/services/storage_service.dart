import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../models/player.dart';

class StorageService {
  StorageService(this._prefs);

  final SharedPreferences _prefs;

  static const _keyPlayerId = 'player_id';
  static const _keyNama = 'nama';
  static const _keyAvatar = 'avatar_color';
  static const _keyKoin = 'koin';
  static const _keyClan = 'clan';
  static const _keySkin = 'skin_id';
  static const _keyUnlockedSkins = 'unlocked_skins';
  static const _keyMuted = 'muted';
  static const _keySfxVolume = 'sfx_volume';
  static const _keyMusicVolume = 'music_volume';
  static const _keyForceFallback = 'force_fallback';

  bool get hasRegisteredName => (nama ?? '').trim().isNotEmpty;
  String? get playerId => _prefs.getString(_keyPlayerId);
  String? get nama => _prefs.getString(_keyNama);
  String get avatarColor => _prefs.getString(_keyAvatar) ?? 'D62828';
  int get koin => _prefs.getInt(_keyKoin) ?? 0;
  String get clan => _prefs.getString(_keyClan) ?? '';
  String get skinId => _prefs.getString(_keySkin) ?? 'default';
  List<String> get unlockedSkins =>
      _prefs.getStringList(_keyUnlockedSkins) ??
      ['sarung_wadimor', 'sendal_swallow', 'galon_aqua'];
  bool get muted => _prefs.getBool(_keyMuted) ?? false;
  double get sfxVolume => _prefs.getDouble(_keySfxVolume) ?? 0.9;
  double get musicVolume => _prefs.getDouble(_keyMusicVolume) ?? 0.45;
  bool get forceFallback => _prefs.getBool(_keyForceFallback) ?? false;

  Future<void> saveIdentity(
      {required String playerId,
      required String nama,
      required String avatarColor}) async {
    await _prefs.setString(_keyPlayerId, playerId);
    await _prefs.setString(_keyNama, nama);
    await _prefs.setString(_keyAvatar, avatarColor);
  }

  Future<void> saveName(String nama) => _prefs.setString(_keyNama, nama);
  Future<void> saveAvatar(String hex) => _prefs.setString(_keyAvatar, hex);
  Future<void> saveKoin(int koin) => _prefs.setInt(_keyKoin, koin);
  Future<void> saveClan(String clan) => _prefs.setString(_keyClan, clan);
  Future<void> saveSkin(String skinId) => _prefs.setString(_keySkin, skinId);
  Future<void> saveMuted(bool value) => _prefs.setBool(_keyMuted, value);
  Future<void> saveSfxVolume(double value) =>
      _prefs.setDouble(_keySfxVolume, value);
  Future<void> saveMusicVolume(double value) =>
      _prefs.setDouble(_keyMusicVolume, value);
  Future<void> saveForceFallback(bool value) =>
      _prefs.setBool(_keyForceFallback, value);

  Future<void> unlockSkin(String skinId) async {
    final skins = unlockedSkins;
    if (skins.contains(skinId)) return;
    await _prefs.setStringList(_keyUnlockedSkins, [...skins, skinId]);
  }

  Future<int> addKoin(int amount) async {
    final next = (koin + amount).clamp(0, 999999);
    await saveKoin(next);
    return next;
  }

  Player get localPlayer => Player(
        id: playerId ?? '',
        nama: nama ?? 'Pemain',
        avatarColor: avatarColor,
        clan: clan,
        skinId: skinId,
        koin: koin,
        hp: AppConstants.maxHp,
      );
}
