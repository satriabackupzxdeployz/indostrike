import 'dart:async';

import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../core/formatters.dart';
import '../core/service_locator.dart';
import 'game_scope.dart';
import 'widgets/red_white_button.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _clan = TextEditingController();

  @override
  void initState() {
    super.initState();
    _name.text = sl<StorageService>().nama ?? '';
    _clan.text = sl<StorageService>().clan;
  }

  @override
  void dispose() {
    _name.dispose();
    _clan.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    final value = Formatters.cleanName(_name.text);
    if (value.isEmpty || value.length > AppConstants.maxNameLength) return;
    final storage = sl<StorageService>();
    await storage.saveName(value);
    await sl<FirebaseService>().updateName(storage.playerId ?? '', value);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Nama jadi $value')));
  }

  @override
  Widget build(BuildContext context) {
    final controller = GameScope.of(context);
    final storage = sl<StorageService>();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const FlagHeader(title: 'Setting', subtitle: 'Nama, suara, kamera, dan squad.'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text('GANTI NAMA', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _name,
                    maxLength: AppConstants.maxNameLength,
                    decoration: const InputDecoration(labelText: 'Nama baru'),
                  ),
                  const SizedBox(height: 8),
                  RedWhiteButton(label: 'Simpan Nama', icon: Icons.save, onPressed: () => unawaited(_saveName())),
                  const Divider(height: 36),
                  const Text('SUARA', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
                  ListenableBuilder(
                    listenable: controller,
                    builder: (context, _) => SwitchListTile(
                      title: const Text('Mute semua suara'),
                      value: controller.muted,
                      onChanged: (_) => unawaited(controller.toggleMute()),
                    ),
                  ),
                  const Text('Volume SFX', style: TextStyle(fontWeight: FontWeight.w700)),
                  Slider(
                    value: storage.sfxVolume,
                    onChanged: (value) => unawaited(controller.setVolumes(sfx: value)),
                  ),
                  const Text('Volume Musik / Ambient', style: TextStyle(fontWeight: FontWeight.w700)),
                  Slider(
                    value: storage.musicVolume,
                    onChanged: (value) => unawaited(controller.setVolumes(music: value)),
                  ),
                  const Divider(height: 36),
                  const Text('KAMERA', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
                  StatefulBuilder(
                    builder: (context, setState) => SwitchListTile(
                      title: const Text('Paksa mode fallback (lapangan 3D)'),
                      subtitle: const Text('AR tetap mode utama. Matikan kalau HP panas.'),
                      value: storage.forceFallback,
                      onChanged: (value) async {
                        await storage.saveForceFallback(value);
                        setState(() {});
                      },
                    ),
                  ),
                  const Divider(height: 36),
                  const Text('CLAN / SQUAD', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _clan,
                    maxLength: 18,
                    decoration: const InputDecoration(labelText: 'Contoh: OSIS GACOR / KELAS 11-2'),
                  ),
                  const SizedBox(height: 8),
                  RedWhiteButton(
                    label: 'Simpan Squad',
                    icon: Icons.groups,
                    onPressed: () => unawaited(sl<StorageService>().saveClan(_clan.text.trim())),
                  ),
                  const SizedBox(height: 26),
                  const Text(
                    'Semua skin & koin cuma kosmetik. Tidak ada top-up uang asli, tidak ada daily mission.',
                    style: TextStyle(fontSize: 12, color: Colors.black54, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: RedWhiteButton(
                label: 'Kembali',
                icon: Icons.arrow_back,
                secondary: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
