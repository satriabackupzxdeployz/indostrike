import 'package:firebase_core/firebase_core.dart' hide FirebaseService;
import 'package:firebase_database/firebase_database.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/ar_session_service.dart';
import '../services/audio_service.dart';
import '../services/cooldown_service.dart';
import '../services/firebase_service.dart';
import '../services/haptics_service.dart';
import '../services/replay_service.dart';
import '../services/storage_service.dart';
import '../services/voice_chat_service.dart';
import 'constants.dart';

export '../services/ar_session_service.dart';
export '../services/audio_service.dart';
export '../services/cooldown_service.dart';
export '../services/firebase_service.dart';
export '../services/haptics_service.dart';
export '../services/match_controller.dart';
export '../services/replay_service.dart';
export '../services/storage_service.dart';
export '../services/voice_chat_service.dart';

final GetIt sl = GetIt.instance;

Future<void> configureServices() async {
  final preferences = await SharedPreferences.getInstance();
  sl.registerSingleton<StorageService>(StorageService(preferences));

  await Firebase.initializeApp();
  final databaseUrl =
      const String.fromEnvironment(AppConstants.databaseUrlDefine);
  final database = databaseUrl.isEmpty
      ? FirebaseDatabase.instance
      : FirebaseDatabase.instanceFor(
          app: Firebase.app(), databaseURL: databaseUrl);
  final firebase = FirebaseService(database);
  await firebase.initialize();
  sl.registerSingleton<FirebaseService>(firebase);

  final audio = AudioService(serverNow: () => firebase.serverNowMs);
  await audio.initialize();
  audio
    ..setSfxVolume(sl<StorageService>().sfxVolume)
    ..setMusicVolume(sl<StorageService>().musicVolume)
    ..setMuted(sl<StorageService>().muted);
  sl.registerSingleton<AudioService>(audio);

  sl.registerSingleton<ArSessionService>(ArSessionService());
  sl.registerSingleton<CooldownService>(CooldownService()..start());
  sl.registerSingleton<HapticsService>(const HapticsService());
  sl.registerSingleton<ReplayService>(ReplayService());
  sl.registerLazySingleton<VoiceChatService>(
      () => WebRtcVoiceChatService(firebase));
}

Future<void> disposeServices() async {
  await sl<VoiceChatService>().dispose();
  sl<CooldownService>().dispose();
  sl<AudioService>().dispose();
  sl<FirebaseService>().dispose();
  await sl<ArSessionService>().dispose();
  await sl.reset();
}
