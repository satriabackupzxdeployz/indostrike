import 'package:flutter/material.dart';

import 'core/app_theme.dart';
import 'core/service_locator.dart';
import 'ui/game_scope.dart';
import 'ui/game_screen.dart';
import 'ui/lobby_screen.dart';
import 'ui/main_menu_screen.dart';
import 'ui/name_registration_screen.dart';
import 'ui/practice_screen.dart';
import 'ui/quick_play_waiting_screen.dart';
import 'ui/settings_screen.dart';
import 'ui/skin_shop_screen.dart';

class IndoStrikeApp extends StatefulWidget {
  const IndoStrikeApp({super.key});

  @override
  State<IndoStrikeApp> createState() => _IndoStrikeAppState();
}

class _IndoStrikeAppState extends State<IndoStrikeApp> {
  late final MatchController _controller = MatchController(
    firebase: sl<FirebaseService>(),
    audio: sl<AudioService>(),
    ar: sl<ArSessionService>(),
    storage: sl<StorageService>(),
    cooldowns: sl<CooldownService>(),
    haptics: sl<HapticsService>(),
    replay: sl<ReplayService>(),
    voice: sl<VoiceChatService>(),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final registered = sl<StorageService>().hasRegisteredName;
    return GameScope(
      controller: _controller,
      child: MaterialApp(
        title: 'Indo Strike',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        initialRoute: registered ? '/menu' : '/daftar',
        routes: <String, WidgetBuilder>{
          '/daftar': (_) => const NameRegistrationScreen(),
          '/menu': (_) => const MainMenuScreen(),
          '/waiting': (_) => const QuickPlayWaitingScreen(),
          '/practice': (_) => const PracticeScreen(),
          '/lobby': (_) => const LobbyScreen(),
          '/game': (_) => const GameScreen(),
          '/settings': (_) => const SettingsScreen(),
          '/skins': (_) => const SkinShopScreen(),
        },
      ),
    );
  }
}
