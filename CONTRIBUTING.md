# Kontribusi

Indo Strike itu game buat senang-senang. Kalau mau bantu:

1. Fork repo, buat branch `fitur/nama-fitur`.
2. Jalankan `flutter pub get`, `flutter analyze`, `flutter test` sebelum PR.
3. Aset baru harus digenerate ulang lewat `python3 tool/generate_assets.py`
   atau didokumentasikan lisensinya di `docs/ASSET_REFERENCES.md`.
4. Jangan pernah commit `google-services.json`, `key.properties`, `*.jks`, atau token.
5. Jangan tambah daily mission, sistem grind, top-up, atau skin yang nambah damage.

## Aturan main

- Skin = kosmetik murni. Damage cuma boleh di `lib/game/weapons/weapon_catalog.dart`.
- Event Firebase cuma JSON kecil. Dilarang kirim gambar/video/audio lewat RTDB.
- Semua VFX/SFX dirender/diputar lokal di tiap HP.
- Nama pemain selalu diambil dari `pemain/{playerId}/nama`.

## Cek cepat

```bash
flutter analyze
flutter test
python3 tool/generate_assets.py
```
