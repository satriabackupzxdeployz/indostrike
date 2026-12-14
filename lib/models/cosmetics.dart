/// Skin murni kosmetik. Tidak ada satupun yang mengubah damage.
class Skin {
  const Skin({
    required this.id,
    required this.weaponId,
    required this.name,
    required this.colorHex,
    required this.price,
    this.modelAsset = '',
  });

  final String id;
  final String weaponId;
  final String name;
  final String colorHex;
  final int price;
  final String modelAsset;
}

class SkinCatalog {
  const SkinCatalog._();

  static const List<Skin> all = [
    Skin(
        id: 'sarung_wadimor',
        weaponId: 'sarung',
        name: 'Sarung Wadimor',
        colorHex: '1E4E8C',
        price: 0),
    Skin(
        id: 'sarung_bhs',
        weaponId: 'sarung',
        name: 'Sarung BHS',
        colorHex: '7A1F2B',
        price: 120),
    Skin(
        id: 'sarung_kotak',
        weaponId: 'sarung',
        name: 'Sarung Kotak-kotak',
        colorHex: '2E7D32',
        price: 120),
    Skin(
        id: 'sendal_swallow',
        weaponId: 'sendal',
        name: 'Sendal Swallow',
        colorHex: '1565C0',
        price: 0),
    Skin(
        id: 'sendal_jepang',
        weaponId: 'sendal',
        name: 'Sendal Jepit Jepang',
        colorHex: 'F5F5F5',
        price: 100),
    Skin(
        id: 'sendal_emas_skin',
        weaponId: 'sendal',
        name: 'Sendal Emas (cat)',
        colorHex: 'FFC93C',
        price: 250),
    Skin(
        id: 'galon_aqua',
        weaponId: 'galon',
        name: 'Galon Aqua',
        colorHex: '4FC3F7',
        price: 0),
    Skin(
        id: 'galon_le_minerale',
        weaponId: 'galon',
        name: 'Galon Le Minerale',
        colorHex: '0288D1',
        price: 130),
    Skin(
        id: 'galon_isi_ulang',
        weaponId: 'galon',
        name: 'Galon Isi Ulang',
        colorHex: 'B0BEC5',
        price: 90),
  ];

  static List<Skin> forWeapon(String weaponId) =>
      all.where((skin) => skin.weaponId == weaponId).toList();

  static Skin byId(String id) =>
      all.firstWhere((skin) => skin.id == id, orElse: () => all.first);
}

class Emote {
  const Emote({
    required this.id,
    required this.label,
    required this.animation,
    required this.sfxId,
    required this.caption,
  });

  final String id;
  final String label;
  final String animation;
  final String sfxId;
  final String caption;
}

class EmoteCatalog {
  const EmoteCatalog._();

  static const List<Emote> all = [
    Emote(
        id: 'joget_tobelo',
        label: 'Joget Tobelo',
        animation: 'tobelo',
        sfxId: 'emote_tobelo',
        caption: 'EZ!'),
    Emote(
        id: 'ok_gas',
        label: 'Ok Gas',
        animation: 'ok_gas',
        sfxId: 'emote_ok_gas',
        caption: 'OK GAS!'),
    Emote(
        id: 'sujud',
        label: 'Sujud',
        animation: 'sujud',
        sfxId: 'emote_sujud',
        caption: 'Ampun...'),
    Emote(
        id: 'nangis',
        label: 'Nangis',
        animation: 'nangis',
        sfxId: 'emote_nangis',
        caption: 'Hiks!'),
  ];

  static Emote byId(String id) =>
      all.firstWhere((e) => e.id == id, orElse: () => all.first);
}

class Clan {
  const Clan({required this.id, required this.name, this.members = const []});

  final String id;
  final String name;
  final List<String> members;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'members': members};
}
