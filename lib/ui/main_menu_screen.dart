import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/service_locator.dart';
import '../models/room.dart';
import 'game_scope.dart';
import 'widgets/name_avatar.dart';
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

  @override
  void initState() {
    super.initState();
    unawaited(_checkAr());
  }

  Future<void> _checkAr() async {
    final capability = await sl<ArSessionService>().checkSupport();
    if (!mounted) return;
    setState(() => _capability = capability);
  }

  Future<void> _createRoom() async {
    setState(() => _busy = true);
    final controller = GameScope.of(context);
    final result = await controller.createRoom(_mode);
    if (!mounted) return;
    setState(() => _busy = false);
    if (result.isOk) {
      await Navigator.of(context).pushNamed('/lobby');
    } else {
      setState(() => _message = result.error);
    }
  }

  Future<void> _joinRoom() async {
    final code = await showDialog<String>(
      context: context,
      builder: (context) => _JoinRoomDialog(),
    );
    if (code == null || code.trim().isEmpty || !mounted) return;
    setState(() => _busy = true);
    final result = await GameScope.of(context).joinRoom(code);
    if (!mounted) return;
    setState(() => _busy = false);
    if (result.isOk) {
      await Navigator.of(context).pushNamed('/lobby');
    } else {
      setState(() => _message = result.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final storage = sl<StorageService>();
    final capability = _capability;
    final arReady = capability?.canUseAr ?? false;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            FlagHeader(
              title: 'INDO STRIKE',
              subtitle: 'Perang-perangan AR. Map-nya dunia nyata lo.',
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Row(
                children: [
                  NameAvatar(name: storage.nama ?? 'P', colorHex: storage.avatarColor, size: 50),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(storage.nama ?? 'Pemain', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                        Text('🪙 ${storage.koin} koin  •  ${storage.clan.isEmpty ? 'Tanpa squad' : storage.clan}',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black54)),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => unawaited(Navigator.of(context).pushNamed('/settings')),
                    icon: const Icon(Icons.settings, color: AppTheme.merah),
                    tooltip: 'Setting',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: arReady ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: arReady ? Colors.green : Colors.orange),
                ),
                child: Row(
                  children: [
                    Icon(arReady ? Icons.camera_alt : Icons.videocam_off, color: arReady ? Colors.green : Colors.orange),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        capability == null
                            ? 'Mengecek dukungan ARCore...'
                            : arReady
                                ? 'Mode AR AKTIF • kamera belakang = map (${capability.sdkInt >= 26 ? 'Android 8+' : 'Android lama'})'
                                : 'ARCore tidak tersedia • mode fallback lapangan sekolah 3D aktif',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text('PILIH MODE', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final mode in GameMode.values)
                        ChoiceChip(
                          label: Text(mode.label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                          selected: _mode == mode,
                          selectedColor: AppTheme.merah,
                          labelStyle: TextStyle(color: _mode == mode ? Colors.white : AppTheme.hitam),
                          onSelected: (_) => setState(() => _mode = mode),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(_mode.description, style: const TextStyle(fontSize: 13, color: Colors.black54)),
                  const SizedBox(height: 26),
                  RedWhiteButton(
                    label: _busy ? 'Nyambung ke Firebase...' : 'Buat Room',
                    icon: Icons.add_circle_outline,
                    onPressed: _busy ? null : () => unawaited(_createRoom()),
                  ),
                  const SizedBox(height: 12),
                  RedWhiteButton(
                    label: 'Gabung Room (Kode)',
                    icon: Icons.login,
                    secondary: true,
                    onPressed: _busy ? null : () => unawaited(_joinRoom()),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 12),
                    Text(_message!, style: const TextStyle(color: AppTheme.merahTua, fontWeight: FontWeight.w800)),
                  ],
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: RedWhiteButton(
                          label: 'Skin & Koin',
                          icon: Icons.checkroom,
                          secondary: true,
                          compact: true,
                          onPressed: () => unawaited(Navigator.of(context).pushNamed('/skins')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: RedWhiteButton(
                          label: 'Setting',
                          icon: Icons.tune,
                          secondary: true,
                          compact: true,
                          onPressed: () => unawaited(Navigator.of(context).pushNamed('/settings')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  const Center(
                    child: Text(
                      'Cuma buat fun, bukan buat grinding.\nTanpa daily mission • tanpa top-up • tanpa pay-to-win.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.black45),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JoinRoomDialog extends StatefulWidget {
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
      title: const Text('Masukin Kode Room', style: TextStyle(fontWeight: FontWeight.w900)),
      content: TextField(
        controller: _controller,
        maxLength: 5,
        textCapitalization: TextCapitalization.characters,
        autofocus: true,
        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 8),
        decoration: const InputDecoration(hintText: 'A7K2M'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Batal')),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim().toUpperCase()),
          child: const Text('Gabung!'),
        ),
      ],
    );
  }
}
