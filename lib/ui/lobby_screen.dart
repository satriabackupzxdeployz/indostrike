import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';
import '../core/constants.dart';
import '../core/service_locator.dart';
import '../models/player.dart';
import '../models/room.dart';
import 'game_scope.dart';
import 'widgets/name_avatar.dart';
import 'widgets/paper.dart';
import 'widgets/red_white_button.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  @override
  Widget build(BuildContext context) {
    final controller = GameScope.of(context);
    return Scaffold(
      body: PaperBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final room = controller.room;
              final players = controller.players.isEmpty
                  ? <Player>[controller.me]
                  : controller.players;
              final isHost = room?.hostId == controller.me.id;
              return Column(
                children: [
                  FlagHeader(
                    title: 'Kode buat temen',
                    subtitle:
                        '${room?.mode.label ?? 'FFA'} • ${players.length}/${AppConstants.maxPlayersPerRoom} orang',
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                      children: [
                        PaperCard(
                          rotation: -0.01,
                          tape: true,
                          color: const Color(0xFFFFF3CF),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const HandNote(
                                        text:
                                            'Kasih kode ini ke temen sebelah'),
                                    const SizedBox(height: 6),
                                    Text(
                                      room?.code ?? '',
                                      style: const TextStyle(
                                        fontSize: 36,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 8,
                                        color: AppTheme.merahTua,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton.filled(
                                onPressed: () {
                                  unawaited(Clipboard.setData(
                                      ClipboardData(text: room?.code ?? '')));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text(
                                            'Kode nempel, tinggal tempel ke chat.')),
                                  );
                                },
                                icon: const Icon(Icons.copy),
                                tooltip: 'Salin kode',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        PaperCard(
                          rotation: 0.012,
                          color: Colors.white,
                          padding: const EdgeInsets.all(13),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.my_location, color: AppTheme.merah),
                              SizedBox(width: 10),
                              Expanded(
                                child: HandNote(
                                  text:
                                      'Sebelum mulai, semua tunjuk titik yang SAMA di lantai '
                                      '(misal ujung garis lapangan), terus hadapkan HP ke arah yang sama. '
                                      'Biar galonnya nggak nyasar ke meja guru.',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        const MarkerTitle(
                            text: 'Yang udah kumpul', fontSize: 19),
                        const SizedBox(height: 12),
                        for (final player in players)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 9),
                            child: PaperCard(
                              rotation: player.id == controller.me.id
                                  ? -0.008
                                  : 0.006,
                              color: player.ready
                                  ? const Color(0xFFE8F6EA)
                                  : Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              child: Row(
                                children: [
                                  NameAvatar(
                                      name: player.nama,
                                      colorHex: player.avatarColor,
                                      size: 38),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${player.nama}${player.isHost ? ' 👑' : ''}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w900),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          [
                                            if (player.clan.isNotEmpty)
                                              player.clan,
                                            if (room?.mode.isTeamBased == true)
                                              player.team == Team.merah
                                                  ? 'Tim merah'
                                                  : 'Tim biru',
                                            player.ready
                                                ? 'udah siap'
                                                : 'belum siap',
                                          ].join(' • '),
                                          style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    player.ready
                                        ? Icons.check_circle
                                        : Icons.hourglass_empty,
                                    color: player.ready
                                        ? AppTheme.hijau
                                        : Colors.grey,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: Column(
                      children: [
                        RedWhiteButton(
                          label: controller.me.ready ? 'Batal siap' : 'Siap!',
                          icon: Icons.thumb_up,
                          secondary: controller.me.ready,
                          onPressed: () => unawaited(
                            sl<FirebaseService>().setReady(
                              room?.code ?? '',
                              controller.me.id,
                              !controller.me.ready,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        RedWhiteButton(
                          label: isHost ? 'Gas mulai!' : 'Nunggu host...',
                          icon: Icons.play_arrow,
                          onPressed: isHost
                              ? () async {
                                  await controller.startMatch();
                                  if (!context.mounted) return;
                                  await Navigator.of(context)
                                      .pushReplacementNamed('/game');
                                }
                              : null,
                        ),
                        const SizedBox(height: 4),
                        TextButton(
                          onPressed: () async {
                            await controller.leaveRoom();
                            if (!context.mounted) return;
                            Navigator.of(context).pop();
                          },
                          child: const Text('Keluar aja'),
                        ),
                      ],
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
