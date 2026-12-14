import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/constants.dart';
import '../core/service_locator.dart';
import '../models/player.dart';
import 'game_scope.dart';
import 'widgets/name_avatar.dart';
import 'widgets/paper.dart';
import 'widgets/red_white_button.dart';

class QuickPlayWaitingScreen extends StatefulWidget {
  const QuickPlayWaitingScreen({super.key});

  @override
  State<QuickPlayWaitingScreen> createState() => _QuickPlayWaitingScreenState();
}

class _QuickPlayWaitingScreenState extends State<QuickPlayWaitingScreen> {
  Timer? _dotsTimer;
  Timer? _autoStartTimer;
  int _tick = 0;
  bool _autoStarted = false;
  bool _navigated = false;
  bool _syncScheduled = false;
  bool _retrying = false;

  @override
  void initState() {
    super.initState();
    _dotsTimer = Timer.periodic(const Duration(milliseconds: 480), (_) {
      if (mounted) setState(() => _tick++);
    });
  }

  @override
  void dispose() {
    _dotsTimer?.cancel();
    _autoStartTimer?.cancel();
    super.dispose();
  }

  void _scheduleSync(MatchController controller) {
    if (_syncScheduled) return;
    _syncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScheduled = false;
      _sync(controller);
    });
  }

  void _sync(MatchController controller) {
    if (!mounted || _navigated) return;
    if (controller.room?.isPlaying == true) {
      _goToGame();
      return;
    }
    if (!controller.offline && controller.isQuickRoom) {
      _maybeAutoStart(controller);
    }
  }

  void _maybeAutoStart(MatchController controller) {
    if (_autoStarted || _autoStartTimer != null || controller.offline) return;
    if (!controller.canStartQuickMatch) return;
    _autoStarted = true;
    _autoStartTimer = Timer(AppConstants.quickPlayAutoStartDelay, () async {
      if (!mounted || controller.offline) return;
      await controller.startMatch();
      _goToGame();
    });
  }

  void _goToGame() {
    if (_navigated || !mounted) return;
    _navigated = true;
    Navigator.of(context).pushReplacementNamed('/game');
  }

  Future<void> _retry() async {
    setState(() => _retrying = true);
    await GameScope.of(context).retryQuickPlay();
    if (mounted) setState(() => _retrying = false);
  }

  Future<void> _cancel() async {
    await GameScope.of(context).leaveRoom();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final controller = GameScope.of(context);
    return Scaffold(
      body: PaperBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              _scheduleSync(controller);
              final room = controller.room;
              final players = controller.players.isEmpty
                  ? <Player>[controller.me]
                  : controller.players;
              final dots = '.' * (_tick % 4);
              final connected = StreamBuilder<bool>(
                stream: sl<FirebaseService>().connectionStream,
                initialData: false,
                builder: (context, snapshot) => InkSticker(
                  label: snapshot.data == true
                      ? 'SINYAL NYAMBUNG'
                      : 'SINYAL PUTUS',
                  color: snapshot.data == true ? AppTheme.hijau : AppTheme.abu,
                  angle: 0.05,
                ),
              );

              return Column(
                children: [
                  FlagHeader(
                    title: controller.offline
                        ? 'Waduh, sinyalnya...'
                        : 'Nunggu temen nyusul',
                    subtitle: controller.offline
                        ? 'Room umum nggak kebuka. Masih bisa latihan sendiri kok.'
                        : 'Begit ada pemain kedua, FFA langsung jalan sendiri.',
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                      children: [
                        Row(
                          children: [
                            connected,
                            const Spacer(),
                            Text(
                              '${players.length}/${AppConstants.maxPlayersPerRoom} orang',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        PaperCard(
                          rotation: -0.012,
                          tape: true,
                          color: const Color(0xFFFFF3CF),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                controller.offline
                                    ? 'Koneksi room umum kelamaan'
                                    : 'Lagi nunggu${dots.isEmpty ? '' : ' $dots'}',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 8),
                              HandNote(
                                text: controller.offline
                                    ? 'Coba lagi sebentar, atau main latihan dulu. Nggak ada spinner yang nggak kelar-kelar.'
                                    : 'Kode room umum ganti tiap 10 menit dan dibedain per zona waktu. Suruh temen pencet "Gas FFA" juga, nanti ketemu di sini.',
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  const Icon(Icons.tag, size: 18),
                                  const SizedBox(width: 6),
                                  Text(
                                    room?.code ?? '-',
                                    style: const TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 5,
                                      color: AppTheme.merahTua,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        const MarkerTitle(
                            text: 'Yang udah masuk', fontSize: 19),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final player in players)
                              Chip(
                                avatar: NameAvatar(
                                  name: player.nama,
                                  colorHex: player.avatarColor,
                                  size: 24,
                                ),
                                label: Text(
                                  player.id == controller.me.id
                                      ? '${player.nama} (kamu)'
                                      : player.nama,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (players.length < AppConstants.minPlayersToStart)
                          PaperCard(
                            rotation: 0.014,
                            color: Colors.white,
                            child: const HandNote(
                              text:
                                  'Baru kamu doang nih. Biasanya rame kalau temen satu lapangan juga buka aplikasinya.',
                            ),
                          )
                        else
                          PaperCard(
                            rotation: 0.01,
                            color: const Color(0xFFE7F6E9),
                            child: const Text(
                              'Ada lawan! Sebentar lagi masuk lapangan...',
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        if (controller.offline) ...[
                          const SizedBox(height: 22),
                          RedWhiteButton(
                            label: _retrying
                                ? 'Coba lagi...'
                                : 'Coba sambung ulang',
                            icon: Icons.refresh,
                            onPressed:
                                _retrying ? null : () => unawaited(_retry()),
                          ),
                          const SizedBox(height: 10),
                          RedWhiteButton(
                            label: 'Main latihan dulu',
                            icon: Icons.sports_handball,
                            secondary: true,
                            onPressed: () => unawaited(
                              Navigator.of(context)
                                  .pushReplacementNamed('/practice'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: RedWhiteButton(
                      label: 'Batal & balik',
                      icon: Icons.arrow_back,
                      secondary: true,
                      compact: true,
                      onPressed: () => unawaited(_cancel()),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
