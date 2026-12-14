import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../core/service_locator.dart';
import '../game/ar/ar_view.dart';
import '../game/ar/ar_world.dart';
import '../game/ar/fallback_world.dart';
import '../game/indo_strike_game.dart';
import '../models/room.dart';
import '../models/vec3.dart';
import 'game_scope.dart';
import 'hud/action_buttons.dart';
import 'hud/calibration_overlay.dart';
import 'hud/cooldown_bar.dart';
import 'hud/crosshair.dart';
import 'hud/enemy_billboards.dart';
import 'hud/hit_effects_overlay.dart';
import 'hud/hp_bar.dart';
import 'hud/joystick.dart';
import 'hud/kill_cam_overlay.dart';
import 'hud/kill_feed.dart';
import 'hud/leaderboard_panel.dart';
import 'hud/result_podium.dart';
import 'hud/weather_overlay.dart';
import 'hud/weapon_wheel.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  final IndoStrikeGame _game = IndoStrikeGame();
  final ArWorld _arWorld = const ArWorld();
  late MatchController _controller;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _controller = GameScope.of(context);
    _controller.attachGame(_game);
    _prepareAr();
  }

  Future<void> _prepareAr() async {
    final capability = await sl<ArSessionService>().checkSupport();
    final forced = sl<StorageService>().forceFallback;
    final useAr = capability.canUseAr && !forced;
    _controller.setArMode(useAr);
    if (!useAr) {
      await sl<ArSessionService>().setFallbackPose(
        position: const Vec3(0, 1.55, 0),
        yaw: 0,
        pitch: 0,
      );
    }
    await sl<ArSessionService>().setQuality(1);
    unawaited(sl<AudioService>().startAmbient(_controller.weather));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final ar = sl<ArSessionService>();
    if (state == AppLifecycleState.paused) {
      unawaited(ar.pause());
    } else if (state == AppLifecycleState.resumed) {
      unawaited(ar.resume());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final screenSize = MediaQuery.of(context).size;
    _controller.setScreenSize(screenSize);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _controller.leaveRoom();
        if (!context.mounted) return;
        Navigator.of(context)
            .pushNamedAndRemoveUntil('/menu', (route) => false);
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final controller = _controller;
            final billboards = _arWorld.billboards(
              frame: controller.frame,
              size: screenSize,
              players: controller.players,
              localPlayerId: controller.me.id,
            );
            final weapon = controller.currentWeapon;
            final tick = controller.cooldownOf(weapon);
            final locked = !controller.canFire(weapon);

            return HitEffectsOverlay(
              controller: controller,
              child: SizedBox.expand(
                child: Stack(
                  children: [
                    if (!controller.isArMode)
                      Positioned.fill(
                        child: FallbackWorldView(
                          parallax: controller.parallax,
                          weather: controller.weather == Weather.hujan
                              ? 1
                              : controller.weather == Weather.panas
                                  ? 2
                                  : 0,
                        ),
                      ),
                    Positioned.fill(
                      child: ArCameraView(
                        arSession: sl<ArSessionService>(),
                        fallback: !controller.isArMode,
                      ),
                    ),
                    Positioned.fill(
                      child: IgnorePointer(child: GameWidget(game: _game)),
                    ),
                    WeatherOverlay(weather: controller.weather),
                    EnemyBillboards(billboards: billboards, size: screenSize),
                    Crosshair(aiming: controller.aiming, canFire: !locked),
                    Positioned(
                      left: 12,
                      top: 12,
                      child: SafeArea(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            HudIconButton(
                              icon: controller.muted
                                  ? Icons.volume_off
                                  : Icons.volume_up,
                              label: 'SUARA',
                              active: controller.muted,
                              onTap: () => controller.toggleMute(),
                            ),
                            const SizedBox(height: 8),
                            HudIconButton(
                              icon: Icons.emoji_events,
                              label: 'SKOR',
                              active: controller.leaderboardVisible,
                              onTap: controller.toggleLeaderboard,
                            ),
                            const SizedBox(height: 8),
                            HudIconButton(
                              icon: Icons.swap_horiz,
                              label: 'GANTI',
                              onTap: () {
                                final list = controller.inventory;
                                final index =
                                    list.indexWhere((w) => w.id == weapon.id);
                                controller.switchWeapon(
                                    list[(index + 1) % list.length].id);
                              },
                            ),
                            const SizedBox(height: 8),
                            HudIconButton(
                              icon: Icons.mic,
                              label: 'BICARA',
                              active: controller.pushToTalk,
                              onTap: () {},
                              onLongPressStart: () =>
                                  controller.setPushToTalk(true),
                              onLongPressEnd: () =>
                                  controller.setPushToTalk(false),
                            ),
                            const SizedBox(height: 8),
                            HudIconButton(
                              icon: Icons.campaign,
                              label: 'TERIAK',
                              onTap: () => controller.shout(1),
                            ),
                            const SizedBox(height: 8),
                            HudIconButton(
                              icon: Icons.sos,
                              label: 'MAMA!',
                              onTap: () => controller.shout(0),
                            ),
                            const SizedBox(height: 8),
                            HudIconButton(
                              icon: Icons.emoji_people,
                              label: 'JOGET',
                              onTap: () => controller.sendEmote('joget_tobelo'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      right: 12,
                      top: 12,
                      child: SafeArea(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(8)),
                              child: Text(
                                '${controller.room?.code ?? ''} • ${controller.room?.mode.label ?? ''}\n'
                                '${controller.fps} fps • ${controller.isArMode ? "AR" : '3D'} • ${controller.frame.tracking}',
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800),
                              ),
                            ),
                            const SizedBox(height: 8),
                            KillFeed(entries: controller.killFeed),
                            if (controller.leaderboardVisible) ...[
                              const SizedBox(height: 8),
                              LeaderboardPanel(
                                entries: controller.leaderboard,
                                localPlayerId: controller.me.id,
                                redScore: controller.redScore,
                                blueScore: controller.blueScore,
                                teamMode:
                                    controller.room?.mode.isTeamBased ?? false,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      bottom: 120,
                      child: SafeArea(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            OwnHpPanel(
                                hp: controller.hp,
                                name: controller.me.nama,
                                ultimate: controller.ultimateProgress),
                            const SizedBox(height: 12),
                            MiniJoystick(onChanged: controller.setJoystick),
                            const SizedBox(height: 8),
                            const Text('Jalan dikit, jangan cuma muter.',
                                style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      right: 14,
                      bottom: 120,
                      child: SafeArea(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            UltimateButton(controller: controller),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                HudIconButton(
                                  icon: controller.aiming
                                      ? Icons.my_location
                                      : Icons.radio_button_unchecked,
                                  label: 'BIDIK',
                                  active: controller.aiming,
                                  onTap: () =>
                                      controller.setAim(!controller.aiming),
                                ),
                                const SizedBox(width: 8),
                                ThrowButton(controller: controller),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 52,
                      child:
                          SafeArea(child: WeaponWheel(controller: controller)),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 10,
                      child: Center(
                        child: CooldownBar(
                            weapon: weapon, tick: tick, locked: locked),
                      ),
                    ),
                    if (controller.comboMultiplier > 1)
                      const Positioned(
                        top: 110,
                        left: 0,
                        right: 0,
                        child: IgnorePointer(
                          child: Center(
                            child: Text('COMBO! Damage dobel!',
                                style: TextStyle(
                                    color: Color(0xFFFFC93C),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900)),
                          ),
                        ),
                      ),
                    BigBanner(text: controller.bigBanner),
                    ToastBanner(text: controller.toast),
                    if (controller.emoteCaption.isNotEmpty)
                      Positioned(
                        bottom: 210,
                        left: 0,
                        right: 0,
                        child: IgnorePointer(
                          child: Center(
                            child: Text(controller.emoteCaption,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900)),
                          ),
                        ),
                      ),
                    CalibrationOverlay(controller: controller),
                    KillCamOverlay(controller: controller),
                    DeathOverlay(controller: controller),
                    ResultPodium(controller: controller),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
