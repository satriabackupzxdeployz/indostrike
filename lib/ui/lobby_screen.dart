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
      body: SafeArea(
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
                  title: 'ROOM ${room?.code ?? '-'}',
                  subtitle: '${room?.mode.label ?? 'Free For All'} • ${players.length}/${AppConstants.maxPlayersPerRoom} pemain',
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: SelectableText(
                          room?.code ?? '',
                          style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900, letterSpacing: 10, color: AppTheme.merah),
                        ),
                      ),
                      IconButton.filled(
                        onPressed: () {
                          unawaited(Clipboard.setData(ClipboardData(text: room?.code ?? '')));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Kode room disalin!')),
                          );
                        },
                        icon: const Icon(Icons.copy),
                        tooltip: 'Salin kode',
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.kuning),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.my_location, color: AppTheme.merah),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Sebelum main: semua pemain TAP TITIK FISIK YANG SAMA di lantai '
                            '(misal ujung garis lapangan), lalu hadapkan HP ke arah yang sama. '
                            'Ini bikin galon & sendal nempel di tempat yang sama di semua HP.',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: players.length,
                    itemBuilder: (context, index) {
                      final player = players[index];
                      final teamLabel = room?.mode.isTeamBased == true
                          ? (player.team == Team.merah ? 'MERAH' : 'BIRU')
                          : '';
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: NameAvatar(name: player.nama, colorHex: player.avatarColor),
                          title: Text(
                            '${player.nama}${player.isHost ? ' 👑' : ''}',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                          subtitle: Text(
                            [
                              if (player.clan.isNotEmpty) player.clan,
                              if (teamLabel.isNotEmpty) 'Tim $teamLabel',
                              player.ready ? 'SIAP' : 'Belum ready',
                            ].join(' • '),
                          ),
                          trailing: player.ready
                              ? const Icon(Icons.check_circle, color: Colors.green)
                              : const Icon(Icons.hourglass_empty, color: Colors.grey),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      RedWhiteButton(
                        label: controller.me.ready ? 'Batal Ready' : 'Ready!',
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
                        label: 'Start • Gas Main!',
                        icon: Icons.play_arrow,
                        onPressed: isHost
                            ? () async {
                                await controller.startMatch();
                                if (!context.mounted) return;
                                await Navigator.of(context).pushReplacementNamed('/game');
                              }
                            : null,
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () async {
                          await controller.leaveRoom();
                          if (!context.mounted) return;
                          Navigator.of(context).pop();
                        },
                        child: const Text('Keluar room'),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
