# Referensi visual & aset

Model 3D di repo ini **dibuat prosedural** (lihat `tool/generate_models.py`), bukan
hasil scrape. Referensi dipakai untuk menjaga proporsi dan warna agar barangnya
masih khas Indonesia. Semua file audio dibuat dari nol oleh
`tool/generate_assets.py` (sintesis DSP + synthesizer formant), jadi tidak ada
ketergantungan lisensi pihak ketiga.

## Referensi bentuk yang dipakai

| Objek | Referensi | Keputusan model |
| --- | --- | --- |
| Sapu lidi | [Sapu Lidi — Waroeng.nl](https://shop.waroeng.nl/sapu-lidi), [Toko Indonesia](https://tokoindonesia.co.uk/product/indonesian-sapu-lidi-traditional-bamboo-stick-broom) | Gagang kayu panjang + 11 lidi mengembang di ujung, warna bambu |
| Galon 19 L | [Galon Aqua 19L](https://kemasancantik.com/2023/01/24/galon-19-liter-biru/), [UD Adhika](https://ud-adhika.com/detail/51/galon-19-liter-tanpa-kran.html) | Tabung biru bening, bahu menyempit, leher + tutup biru, label putih |
| Sarung | Motif kotak-kotak umum (Wadimor / BHS) | Kain pipih kotak dengan 3 garis warna + aksen emas |
| Sendal jepit | Sandal karet biru (Swallow) + tali jepit | Sol pipih + dua tali V + tonjolan jepit |
| Ember / gayung / panci | Peralatan rumah tangga plastik & aluminium standar | Silinder terpotong / gagang / dua telinga panci |

## Open-source yang jadi acuan arsitektur

- [arcore_flutter_plugin](https://github.com/giandifra/arcore_flutter_plugin) — pola `PlatformView` + `GLSurfaceView` untuk ARCore di Flutter.
- [flutter_arcore_plugin](https://github.com/khalithartmann/flutter_arcore_plugin) — `BackgroundRenderer` kamera OES texture.
- [ARCore Cloud Anchors docs](https://developers.google.com/ar/develop/cloud-anchors) — alasan kami memilih kalibrasi shared-origin lokal (lihat `docs/ARCHITECTURE.md`).
- [Flame](https://pub.dev/packages/flame) — component/particle system untuk layer VFX.
- [sensors_plus](https://pub.dev/packages/sensors_plus) — gyroscope buat parallax & fallback aim.
- [flutter_webrtc](https://pub.dev/packages/flutter_webrtc) — voice chat P2P, signaling lewat RTDB.
- [audioplayers](https://pub.dev/packages/audioplayers) — `setBalance` untuk spatial audio stereo.
- [eSpeak NG](https://github.com/espeak-ng/espeak-ng) — inspirasi synthesizer formant untuk suara robot lucu.

## Mengganti model dengan Blender / TripoSG / Meshy

1. Export ke **glTF 2.0 binary (`.glb`)**, sumbu Y ke atas, satuan meter,
   `+Z` menghadap kamera saat idle, origin di tengah objek.
2. Target ≤ 1500 triangle per senjata, tanpa tekstur 4K (maks 512×512),
   tanpa bone/animasi berat. HP diprioritaskan supaya tidak panas.
3. Timpa file dengan nama yang sama di `assets/models/`, misal
   `assets/models/galon.glb`. Nama file ada di `Weapon.modelAsset`
   (`lib/game/weapons/weapon_catalog.dart`).
4. Renderer native juga punya mesh runtime untuk objek yang bergerak
   (`Meshes.kt` → `buildMeshes()`). Kalau bentuknya diubah, sesuaikan
   `shape` di katalog senjata agar tetap cocok.
5. Jalankan `flutter pub get` (aset sudah terdaftar per direktori) lalu build.

## Mengganti suara

Semua klip ada di `assets/audio/` dengan nama `snake_case.mp3`.
Lihat `docs/README` bagian "Menambah SFX baru".
