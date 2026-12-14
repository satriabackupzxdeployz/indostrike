import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/service_locator.dart';
import '../models/cosmetics.dart';
import 'widgets/red_white_button.dart';

class SkinShopScreen extends StatefulWidget {
  const SkinShopScreen({super.key});

  @override
  State<SkinShopScreen> createState() => _SkinShopScreenState();
}

class _SkinShopScreenState extends State<SkinShopScreen> {
  @override
  Widget build(BuildContext context) {
    final storage = sl<StorageService>();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            FlagHeader(title: 'Skin & Koin', subtitle: '🪙 ${storage.koin} koin • hasil menang, bukan top-up.'),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: SkinCatalog.all.length,
                itemBuilder: (context, index) {
                  final skin = SkinCatalog.all[index];
                  final owned = skin.price == 0 || storage.unlockedSkins.contains(skin.id);
                  final equipped = storage.skinId == skin.id;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(backgroundColor: Formatters.colorFromHex(skin.colorHex), radius: 22),
                      title: Text(skin.name, style: const TextStyle(fontWeight: FontWeight.w900)),
                      subtitle: Text('${Formatters.weaponLabel(skin.weaponId)} • kosmetik, tidak nambah damage'),
                      trailing: equipped
                          ? const Chip(label: Text('Dipakai'))
                          : owned
                              ? FilledButton(
                                  onPressed: () async {
                                    await storage.saveSkin(skin.id);
                                    await sl<FirebaseService>().updateSkin(storage.playerId ?? '', skin.id);
                                    setState(() {});
                                  },
                                  child: const Text('Pakai'),
                                )
                              : FilledButton(
                                  onPressed: storage.koin < skin.price
                                      ? null
                                      : () async {
                                          await storage.addKoin(-skin.price);
                                          await storage.unlockSkin(skin.id);
                                          setState(() {});
                                        },
                                  child: Text('🪙 ${skin.price}'),
                                ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: RedWhiteButton(
                label: 'Kembali',
                secondary: true,
                icon: Icons.arrow_back,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
