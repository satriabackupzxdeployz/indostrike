class AppConstants {
  const AppConstants._();

  static const String appName = 'Indo Strike';
  static const String packageName = 'com.satria.indostrike';
  static const int maxNameLength = 12;
  static const int maxPlayersPerRoom = 12;
  static const int minPlayersToStart = 2;
  static const Duration quickPlayWindow = Duration(minutes: 10);
  static const Duration quickPlayAutoStartDelay = Duration(seconds: 2);
  static const Duration networkTimeout = Duration(seconds: 6);
  static const Duration quickPlayRoomSyncTimeout = Duration(seconds: 3);
  static const int maxHp = 100;

  static const String arViewType = 'com.satria.indostrike/ar_view';
  static const String deviceChannel = 'com.satria.indostrike/device';
  static const String arMethodChannelPrefix = 'com.satria.indostrike/ar_';
  static const String arFrameChannelPrefix = 'com.satria.indostrike/ar_frame_';

  static const String databaseUrlDefine = 'FIREBASE_DATABASE_URL';
  static const String voiceAppIdDefine = 'VOICE_APP_ID';

  static const Duration respawnDelay = Duration(seconds: 3);
  static const Duration killCamDuration = Duration(seconds: 3);
  static const Duration slowMotionDuration = Duration(milliseconds: 500);
  static const Duration comboWindow = Duration(seconds: 3);
  static const Duration dropBoxInterval = Duration(minutes: 1);
  static const Duration teamDeathmatchDuration = Duration(minutes: 5);
  static const Duration posePublishInterval = Duration(milliseconds: 100);
  static const Duration eventReplayWindow = Duration(seconds: 5);

  static const double gravity = -9.81;
  static const double headHeight = 1.55;
  static const double playerHitRadius = 0.36;
  static const double headshotHeight = 1.42;
  static const double ultimateMax = 100;
  static const double ultimatePerHit = 18;
  static const double ultimatePerDamageTaken = 10;

  static const int maxLeaderboardRows = 12;
}

class FirebasePaths {
  const FirebasePaths._();

  static const String pemain = 'pemain';
  static const String rooms = 'rooms';

  static String profile(String playerId) => '$pemain/$playerId';
  static String nama(String playerId) => '$pemain/$playerId/nama';
  static String hp(String playerId) => '$pemain/$playerId/hp';
  static String room(String code) => '$rooms/$code';
  static String members(String code) => '$rooms/$code/players';
  static String member(String code, String playerId) =>
      '$rooms/$code/players/$playerId';
  static String events(String code) => '$rooms/$code/events';
  static String event(String code, String eventId) =>
      '$rooms/$code/events/$eventId';
  static String leaderboard(String code) => '$rooms/$code/leaderboard';
  static String nameLocks(String code) => '$rooms/$code/nameLocks';
  static String cooldowns(String code) => '$rooms/$code/cooldowns';
  static String cooldown(String code, String playerId, String weaponId) =>
      '$rooms/$code/cooldowns/$playerId/$weaponId';
  static String dropBoxes(String code) => '$rooms/$code/dropBoxes';
  static String voiceSignals(String code) => '$rooms/$code/voiceSignals';
  static const String serverTimeOffset = '.info/serverTimeOffset';
  static const String connected = '.info/connected';
}
