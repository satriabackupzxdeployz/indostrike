import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/service_locator.dart';
import '../models/room.dart';
import 'game_scope.dart';
import 'widgets/name_avatar.dart';
import 'widgets/paper.dart';
import 'widgets/red_white_button.dart';

class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> {
  GameMode _mode = GameMode.ffa;
  ArCapability? _capability;
  String? _message;
  bool _busy = false;
  String _busyLabel = '';
  bool _online = false;
  StreamSubscription<bool>? _connectionSub;

  @override
  void initState() {
    super.initState();
    unawaited(_checkAr());
    _connectionSub = sl<FirebaseService>().connectionStream.listen((online) {
      if (mounted) setState(() => _online = online);
    });
  }

  @override
  void dispose() {
    unawaited(_connectionSub?.cancel());
    super.dispose();
  }

  Future<void> _checkAr() async {
    final capability = await sl<ArSessionService>().checkSupport();
    if (!mounted) return;
    setState(() => _capability = capability);
  }

  void _startBusy(String label) {
    setState(() {
      _busy = true;
      _busyLabel = label;
      _message = null;
    });
  }

  void _stopBusy() {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _busyLabel = '';
    });
  }

  Future<void> _quickPlay() async {
    _startBusy('Lagi cari room umum...');
    final result = await GameScope.of(context).quickPlayFfa();
    _stopBusy();
    if (result.isOk) {
      if (!mounted) return;
      await Navigator.of(context).pushNamed('/waiting');
    } else {
      if (mounted) setState(() => _message = result.error);
    }
  }

  Future<void> _createRoom() async {
    _startBusy('Lagi bikin room...');
    final result = await GameScope.of(context).createRoom(_mode);
    _stopBusy();
    if (result.isOk) {
      if (!mounted) return;
      await Navigator.of(context).pushNamed('/lobby');
    } else {
      if (mounted) setState(() => _message = result.error);
    }
  }

  Future<void> _joinRoom() async {
    final code = await showDialog<String>(
      context: context,
      builder: (context) => const _JoinRoomDialog(),
    );
    if (code == null || code.trim().isEmpty || !mounted) return;
    _startBusy('Lagi masuk room...');
    final result = await GameScope.of(context).joinRoom(code);
    _stopBusy();
    if (result.isOk) {
      if (!mounted) return;
      await Navigator.of(context).pushNamed('/lobby');
    } else {
      if (mounted) setState(() => _message = result.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final storage = sl<StorageService>();
    final capability = _capability;
    final arReady = capability?.canUseAr ?? false;
    return Scaffold(
      body: PaperBackground(
        child: SafeArea(
          child: Column(
            children: [
              const FlagHeader(
                title: 'INDO STRIKE',
                subtitle: 'Lapangan sekolah, tapi ada galon terbang.',
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                  children: [
                    PaperCard(
                      rotation: -0.008,
                      tape: true,
                      child: Row(
                        children: [
                          NameAvatar(
                            name: storage.nama ?? 'P',
                            colorHex: storage.avatarColor,
                            size: 48,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Halo, ${storage.nama ?? 'Pemain'}',
                                  style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w900),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${storage.koin} koin • ${storage.clan.isEmpty ? 'belum ikut squad' : storage.clan}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF5A554D),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => unawaited(
                                Navigator.of(context).pushNamed('/settings')),
                            icon: const Icon(Icons.tune,
                                color: AppTheme.merahTua),
                            tooltip: 'Atur-atur',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        InkSticker(
                          label:
                              _online ? 'SINYAL NYAMBUNG' : 'SINYAL LAGI PUTUS',
                          color: _online ? AppTheme.hijau : AppTheme.abu,
                          angle: 0.04,
                        ),
                        const Spacer(),
                        const HandNote(
                            text: 'butuh koneksi buat main rame-rame'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    PaperCard(
                      rotation: 0.01,
                      color: arReady
                          ? const Color(0xFFE6F5E9)
                          : const Color(0xFFFFF0D8),
                      padding: const EdgeInsets.all(13),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            arReady ? Icons.camera_alt : Icons.videocam_off,
                            color: arReady ? AppTheme.hijau : AppTheme.merah,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: HandNote(
                              text: capability == null
                                  ? 'Lagi ngecek kamera belakang...'
                                  : arReady
                                      ? 'AR jalan. Kamera belakang jadi lapangannya.'
                                      : 'Lapangan AR nggak kebuka di HP ini. Pindah ke lapangan 3D dulu, tetap bisa main.',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const MarkerTitle(text: 'Mau main apa?', fontSize: 21),
                    const SizedBox(height: 14),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final width = (constraints.maxWidth - 10) / 2;
                        return Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (var i = 0; i < GameMode.values.length; i++)
                              SizedBox(
                                width: width,
                                child: _ModeCard(
                                  index: i + 1,
                                  mode: GameMode.values[i],
                                  selected: _mode == GameMode.values[i],
                                  onTap: () => setState(
                                      () => _mode = GameMode.values[i]),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    HandNote(text: _mode.description),
                    const SizedBox(height: 24),
                    RedWhiteButton(
                      label: _busy ? _busyLabel : 'Gas FFA sekarang',
                      caption: _busy
                          ? null
                          : 'Langsung masuk room umum, nggak usah bikin kode dulu.',
                      icon: Icons.bolt,
                      onPressed: _busy ? null : () => unawaited(_quickPlay()),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: RedWhiteButton(
                            label: 'Bikin room',
                            icon: Icons.group_add,
                            secondary: true,
                            compact: true,
                            onPressed:
                                _busy ? null : () => unawaited(_createRoom()),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: RedWhiteButton(
                            label: 'Punya kode?',
                            icon: Icons.login,
                            secondary: true,
                            compact: true,
                            onPressed:
                                _busy ? null : () => unawaited(_joinRoom()),
                          ),
                        ),
                      ],
                    ),
                    if (_message != null) ...[
                      const SizedBox(height: 14),
                      PaperCard(
                        rotation: -0.01,
                        color: const Color(0xFFFFE3E0),
                        child: Text(
                          _message!,
                          style: const TextStyle(
                            color: AppTheme.merahTua,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: RedWhiteButton(
                            label: 'Ganti baju',
                            icon: Icons.checkroom,
                            secondary: true,
                            compact: true,
                            onPressed: () => unawaited(
                                Navigator.of(context).pushNamed('/skins')),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: RedWhiteButton(
                            label: 'Atur-atur',
                            icon: Icons.tune,
                            secondary: true,
                            compact: true,
                            onPressed: () => unawaited(
                                Navigator.of(context).pushNamed('/settings')),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Center(
                      child: HandNote(
                        text:
                            'Nggak ada top-up, nggak ada misi harian.\nMain pas sempat, terus beres.',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.index,
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final int index;
  final GameMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: PaperCard(
        rotation: selected ? -0.018 : 0.008,
        color: selected ? const Color(0xFFFFE1DE) : Colors.white,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Text(
                  '0$index',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.merahTua,
                  ),
                ),
                const Spacer(),
                if (selected) const InkSticker(label: 'INI', angle: 0.1),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              mode.label,
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w900, height: 1.1),
            ),
            const SizedBox(height: 6),
            Text(
              mode.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 10.5, fontWeight: FontWeight.w600, height: 1.25),
            ),
          ],
        ),
      ),
    );
  }
}

class _JoinRoomDialog extends StatefulWidget {
  const _JoinRoomDialog();

  @override
  State<_JoinRoomDialog> createState() => _JoinRoomDialogState();
}

class _JoinRoomDialogState extends State<_JoinRoomDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.putih,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: const BorderSide(color: AppTheme.hitam, width: 2),
      ),
      title: const Text('Kode dari temen?',
          style: TextStyle(fontWeight: FontWeight.w900)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const HandNote(text: 'Biasanya 5 huruf, diketik di HP sebelah.'),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            maxLength: 5,
            textCapitalization: TextCapitalization.characters,
            autofocus: true,
            style: const TextStyle(
                fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 8),
            decoration: const InputDecoration(hintText: 'A7K2M'),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Batal')),
        FilledButton(
          onPressed: () =>
              Navigator.of(context).pop(_controller.text.trim().toUpperCase()),
          child: const Text('Gas masuk'),
        ),
      ],
    );
  }
}
