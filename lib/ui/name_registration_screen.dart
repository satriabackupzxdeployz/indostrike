import 'dart:async';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';

import '../core/app_theme.dart';
import '../core/constants.dart';
import '../core/formatters.dart';
import '../core/service_locator.dart';
import '../models/player.dart';
import 'widgets/red_white_button.dart';

class NameRegistrationScreen extends StatefulWidget {
  const NameRegistrationScreen({super.key});

  @override
  State<NameRegistrationScreen> createState() => _NameRegistrationScreenState();
}

class _NameRegistrationScreenState extends State<NameRegistrationScreen> {
  final TextEditingController _nameController = TextEditingController();
  static const List<String> _avatarColors = [
    'D62828', '1565C0', '2E7D32', 'FFC93C',
    '7B1FA2', 'EF6C00', '00838F', '455A64',
  ];
  String _selectedColor = _avatarColors.first;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = Formatters.cleanName(_nameController.text);
    if (name.isEmpty) {
      setState(() => _error = 'Nama tidak boleh kosong!');
      return;
    }
    if (name.length > AppConstants.maxNameLength) {
      setState(() => _error = 'Maksimal ${AppConstants.maxNameLength} karakter');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });

    await Permission.camera.request();
    await Permission.microphone.request();

    final playerId = const Uuid().v4();
    await sl<StorageService>().saveIdentity(
      playerId: playerId,
      nama: name,
      avatarColor: _selectedColor,
    );
    final player = Player(id: playerId, nama: name, avatarColor: _selectedColor);
    await sl<FirebaseService>().saveProfile(player);
    unawaited(sl<AudioService>().play('ui_gas'));
    if (!mounted) return;
    await Navigator.of(context).pushReplacementNamed('/menu');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const FlagHeader(
              title: 'Siapa Nama Kamu?',
              subtitle: 'Nama ini muncul di atas kepala, kill feed, leaderboard & kill cam.',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 12),
                  TextField(
                    controller: _nameController,
                    maxLength: AppConstants.maxNameLength,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                    decoration: InputDecoration(
                      labelText: 'Nama panggilan',
                      hintText: 'Satria',
                      errorText: _error,
                      counterText: '${_nameController.text.length}/${AppConstants.maxNameLength}',
                      prefixIcon: const Icon(Icons.badge_outlined, color: AppTheme.merah),
                    ),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => unawaited(_submit()),
                  ),
                  const SizedBox(height: 24),
                  const Text('Pilih warna / avatar lucu', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final color in _avatarColors)
                        GestureDetector(
                          onTap: () => setState(() => _selectedColor = color),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: Formatters.colorFromHex(color),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _selectedColor == color ? AppTheme.hitam : Colors.white,
                                width: _selectedColor == color ? 4 : 2,
                              ),
                              boxShadow: _selectedColor == color
                                  ? const [BoxShadow(color: Color(0x55000000), blurRadius: 10)]
                                  : null,
                            ),
                            child: Center(
                              child: Text(
                                _nameController.text.isEmpty ? '😎' : _nameController.text[0].toUpperCase(),
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    'Kamera belakang jadi map-nya. Jalan, lari, dan ngumpet di balik tembok beneran!',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black54),
                  ),
                  const SizedBox(height: 24),
                  RedWhiteButton(
                    label: _saving ? 'Sebentar...' : 'Gas Main!',
                    icon: Icons.rocket_launch,
                    onPressed: _saving ? null : () => unawaited(_submit()),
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
