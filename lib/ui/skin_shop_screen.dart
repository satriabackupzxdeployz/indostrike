import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/service_locator.dart';
import '../models/cosmetics.dart';
import 'widgets/paper.dart';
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
      body: PaperBackground(
        child: SafeArea(
          child: Column(
            children: [
              FlagHeader(
                title: 'Ganti baju',
                subtitle:
                    '${storage.koin} koin • dapet dari main, bukan dari dompet.',
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: SkinCatalog.all.length,
                  itemBuilder: (context, index) {
                    final skin = SkinCatalog.all[index];
                    final owned = skin.price == 0 ||
                        storage.unlockedSkins.contains(skin.id);
                    final equipped = storage.skinId == skin.id;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: PaperCard(
                        rotation: index.isEven ? -0.007 : 0.007,
                        color:
                            equipped ? const Color(0xFFFFF0C9) : Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor:
                                  Formatters.colorFromHex(skin.colorHex),
                              radius: 21,
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    skin.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w900),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${Formatters.weaponLabel(skin.weaponId)} • kosmetik doang, nggak nambah damage',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            equipped
                                ? const InkSticker(
                                    label: 'LAGI DIPAKAI', angle: 0.05)
                                : owned
                                    ? FilledButton(
                                        onPressed: () async {
                                          await storage.saveSkin(skin.id);
                                          await sl<FirebaseService>()
                                              .updateSkin(
                                                  storage.playerId ?? '',
                                                  skin.id);
                                          setState(() {});
                                        },
                                        child: const Text('Pakai ini'),
                                      )
                                    : FilledButton(
                                        onPressed: storage.koin < skin.price
                                            ? null
                                            : () async {
                                                await storage
                                                    .addKoin(-skin.price);
                                                await storage
                                                    .unlockSkin(skin.id);
                                                setState(() {});
                                              },
                                        child: Text('🪙 ${skin.price}'),
                                      ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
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
      ),
    );
  }
}
