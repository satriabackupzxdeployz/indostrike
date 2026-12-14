import 'dart:async';

import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../core/formatters.dart';
import '../core/service_locator.dart';
import 'game_scope.dart';
import 'widgets/paper.dart';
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Oke, sekarang panggilannya $value')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = GameScope.of(context);
    final storage = sl<StorageService>();
    return Scaffold(
      body: PaperBackground(
        child: SafeArea(
          child: Column(
            children: [
              const FlagHeader(
                title: 'Atur-atur',
                subtitle: 'Nama, suara, kamera, sama squad.',
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const MarkerTitle(text: 'Ganti nama', fontSize: 19),
                    const SizedBox(height: 12),
                    PaperCard(
                      rotation: -0.008,
                      child: Column(
                        children: [
                          TextField(
                            controller: _name,
                            maxLength: AppConstants.maxNameLength,
                            decoration:
                                const InputDecoration(labelText: 'Nama baru'),
                          ),
                          const SizedBox(height: 10),
                          RedWhiteButton(
                            label: 'Simpan nama',
                            icon: Icons.save,
                            compact: true,
                            onPressed: () => unawaited(_saveName()),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const MarkerTitle(text: 'Suara', fontSize: 19),
                    const SizedBox(height: 10),
                    PaperCard(
                      rotation: 0.008,
                      child: Column(
                        children: [
                          ListenableBuilder(
                            listenable: controller,
                            builder: (context, _) => SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Diemin semua suara'),
                              value: controller.muted,
                              onChanged: (_) =>
                                  unawaited(controller.toggleMute()),
                            ),
                          ),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text('Volume efek',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          Slider(
                            value: storage.sfxVolume,
                            onChanged: (value) =>
                                unawaited(controller.setVolumes(sfx: value)),
                          ),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text('Volume musik / angin-anginan',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          Slider(
                            value: storage.musicVolume,
                            onChanged: (value) =>
                                unawaited(controller.setVolumes(music: value)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const MarkerTitle(text: 'Kamera', fontSize: 19),
                    const SizedBox(height: 10),
                    PaperCard(
                      rotation: -0.006,
                      child: StatefulBuilder(
                        builder: (context, setState) => SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Paksa lapangan 3D'),
                          subtitle: const Text(
                              'Buat HP yang AR-nya suka ngaco atau cepet panas.'),
                          value: storage.forceFallback,
                          onChanged: (value) async {
                            await storage.saveForceFallback(value);
                            setState(() {});
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const MarkerTitle(text: 'Squad', fontSize: 19),
                    const SizedBox(height: 12),
                    PaperCard(
                      rotation: 0.01,
                      child: Column(
                        children: [
                          TextField(
                            controller: _clan,
                            maxLength: 18,
                            decoration: const InputDecoration(
                                labelText: 'Contoh: OSIS GACOR / KELAS 11-2'),
                          ),
                          const SizedBox(height: 10),
                          RedWhiteButton(
                            label: 'Simpan squad',
                            icon: Icons.groups,
                            compact: true,
                            onPressed: () => unawaited(sl<StorageService>()
                                .saveClan(_clan.text.trim())),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Center(
                      child: HandNote(
                        text:
                            'Skin & koin cuma buat gaya. Nggak ada yang bisa dibeli pakai uang beneran.',
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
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
      ),
    );
  }
}
