# 🇮🇩 Indo Strike

**Game AR FPS perang-perangan kasual khas Indonesia.** Kamera belakang HP adalah
**map-nya** — lapangan sekolah, koridor, halaman rumah, tiang, dan tembok beneran
jadi arena. 4–12 pemain dalam satu room, cuma buat fun: **tanpa daily mission,
tanpa grinding, tanpa top-up, tanpa pay-to-win**.

| | |
| --- | --- |
| Package | `com.satria.indostrike` |
| Minimum Android | API 26 / Android 8.0 |
| ABI | `armeabi-v7a` + `arm64-v8a` dalam **satu APK universal** |
| Engine | Flutter / Dart + Flame (VFX 2D) + ARCore native (`GLSurfaceView`) |
| Backend | Firebase Realtime Database — **hanya JSON event kecil** |

---

## Daftar isi

1. [Arsitektur sistem](#1-arsitektur-sistem)
2. [Prasyarat](#2-prasyarat)
3. [Setup Firebase Realtime Database](#3-setup-firebase-realtime-database)
4. [Struktur data di Firebase](#4-struktur-data-di-firebase)
5. [Jalankan & build lokal](#5-jalankan--build-lokal)
6. [Build APK lewat GitHub Actions](#6-build-apk-lewat-github-actions)
7. [Cara main & kalibrasi AR](#7-cara-main--kalibrasi-ar)
8. [Cara ganti model 3D](#8-cara-ganti-model-3d)
9. [Cara tambah senjata baru](#9-cara-tambah-senjata-baru)
10. [Cara tambah SFX baru](#10-cara-tambah-sfx-baru)
11. [Daftar senjata](#11-daftar-senjata)
12. [Mode game](#12-mode-game)
13. [Struktur folder](#13-struktur-folder)
14. [Catatan teknis & batasan yang jujur](#14-catatan-teknis--batasan-yang-jujur)

---

## 1. Arsitektur sistem

Penjelasan lengkap ada di [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md). Ringkasnya:

### Daftar nama
`main.dart` → `StorageService.hasRegisteredName` menentukan apakah user masuk ke
`NameRegistrationScreen` ("Siapa Nama Kamu?") atau langsung ke menu. Nama disimpan
**ganda**: `SharedPreferences` (lokal, biar bisa skip) dan
`pemain/{playerId}/nama` di RTDB. Keunikan per room diamankan transaksi di
`rooms/{code}/nameLocks`: kalau ada `Satria` lagi, otomatis jadi `Satria_2`.
Satu sumber nama ini dipakai billboard HP, kill feed, leaderboard, dan kill cam.

### Kamera belakang = map
`MainActivity` mendaftarkan `ArViewFactory` → `ArView` (Kotlin) yang memegang
`Session` ARCore + `GLSurfaceView`. `BackgroundRenderer` menggambar frame kamera
asli lewat texture `GL_TEXTURE_EXTERNAL_OES`. Di atasnya, Flutter menumpuk layer
transparan (`PlatformViewLink` + `AndroidViewSurface`, **hybrid composition** —
Virtual Display tidak bisa merender GL). Objek 3D (musuh, proyektil, drop box,
tangan FPS) ditanam sebagai **anchor di koordinat dunia nyata**.

Tiap HP mengetuk **titik fisik yang sama** (ujung garis lapangan, misalnya) dan
menghadap arah yang sama → `setOrigin()` memetakan pose ARCore lokal ke satu
sistem koordinat bersama. Ini pengganti Cloud Anchors yang butuh API cloud
berbayar; cocok untuk main di sekolah/halaman rumah. Lihat `SharedOrigin`.

Billboard nama + HP bar dihitung Dart dengan matriks `viewProjection` yang
dikirim native (20 Hz): `ArFrame.project()` mengubah titik 3D di atas kepala
musuh jadi koordinat layar, diskalakan `∝ 1/jarak`.

Gerak fisik = pose ARCore (jalan, lari, ngumpet di balik tembok asli).
`MiniJoystick` hanya alternatif. Kalau ARCore/kamera belakang tidak ada,
`FallbackWorldView` menggambar lapangan sekolah 3D prosedural — **AR tetap
mode utama**.

### Event `throw`
Penembak menulis satu JSON ke `rooms/{code}/events` dengan `ServerValue.timestamp`:

```json
{
  "type": "throw",
  "senderId": "p1",
  "senderName": "Satria",
  "weaponId": "galon",
  "projectileId": "8f3c...",
  "targetId": "p2",
  "position": { "x": 0.1, "y": 1.4, "z": -0.4 },
  "velocity": { "x": 0.2, "y": 1.6, "z": -12.9 },
  "comboMultiplier": 1,
  "ts": 1765000000000
}
```

**Tidak ada video, gambar, atau stream audio yang dikirim.** Tiap HP menerima
event lewat `orderByChild('ts').startAt(...)` + `onChildAdded`, lalu menjalankan
`ProjectileSimulator` sendiri dengan gravitasi −9.81, drag, dan pantulan.

### VFX & SFX lokal di semua HP
Event `sfx` cuma `{sfxId, position, volume, ts}`. `SfxCatalog` memetakan
`sfxId` ke file `assets/audio/*.mp3` **yang identik di semua HP**.
`AudioService` menghitung gain `1/(1+0.11·d²)` dan pan stereo dari vektor kanan
kamera, lalu memutar file lokal. Kompensasi latency pakai `info/serverTimeOffset`,
jadi "DUAR!" terdengar bersamaan di HP pelempar **dan** HP korban, tanpa
ngirim audio. Ledakan = particle system runtime Flame (api + asap + tetesan air
+ shockwave ring + screen flash), bukan video.

### Cooldown anti-spam
Dua lapis: `CooldownService` (timer lokal, bar UI abu-abu, toast
"Cooldown! Tunggu X detik lagi") **dan** transaksi RTDB di
`rooms/{code}/cooldowns/{playerId}/{weaponId}` berbasis timestamp server.
`validateAndStampThrow()` menolak event yang terlalu cepat walaupun client
di-modif. Galon 8 detik, Sapu Lidi 15 detik.

### HP bar, leaderboard, efek kena hit
HP dari `pemain/{id}/hp` (transaksi saat damage). **Klien korban** yang
mendeteksi tabrakan proyektil dengan hitbox-nya sendiri lalu memanggil
`applyDamage()` (deduplikasi lewat `hitClaims/{projectileId}`), sehingga tidak
ada klien yang bisa mengaku-aku kena hit. `hp_update` menaikkan/menurunkan bar
dengan animasi, warna hijau / kuning / merah berkedip, dan angka `-70`.

Event `damage` memicu 6 efek sekaligus di HP korban: vignette merah, splatter
PNG 0.3 detik, camera shake, haptic 200/500 ms, panah arah serangan, dan SFX.
Kill → "KILL! +100" + confetti + "Nice! Kill!", slow motion 0.5 detik untuk kill
jarak jauh, kill cam 3 detik dari ring buffer pose si pembunuh, respawn 3 detik.
Leaderboard dihitung dari `kill`/`death`, dipublish ke
`rooms/{code}/leaderboard` dan ditampilkan lewat tombol trophy saat main.

### Voice chat
`WebRtcVoiceChatService` memakai WebRTC P2P. Firebase **tetap hanya membawa
JSON signaling** (offer/answer/ICE) di `rooms/{code}/voiceSignals/{playerId}`.
Tombol teriak cepat murni event `sfx` + file lokal, jadi tetap jalan walau mic
ditolak.

---

## 2. Prasyarat

- Flutter `3.50.3` (Dart `3.14.3`) atau lebih baru, Android SDK 37.1 untuk `compileSdk`, JDK 21.
- HP Android 8+ dengan **Google Play Services for AR** untuk mode AR.
  Tanpa itu game tetap jalan di mode fallback.
- Python 3 + `numpy`, `pillow`, `lameenc` kalau mau regenerate aset:
  ```bash
  python3 -m pip install numpy pillow lameenc
  python3 tool/generate_assets.py
  ```
  Aset sudah ikut di repo, jadi langkah ini opsional.

---

## 3. Setup Firebase Realtime Database

1. Buka [Firebase Console](https://console.firebase.google.com/) → **Add project**
   (misal `indostrike-37a8f`).
2. **Build → Realtime Database → Create Database**. Pilih region terdekat
   (contoh `asia-southeast1`) dan mulai dalam **test mode** sementara.
   Catat URL-nya, bentuknya:
   `https://indostrike-37a8f-default-rtdb.asia-southeast1.firebasedatabase.app`.
3. **Build → Authentication → Sign-in method** → aktifkan **Anonymous**.
   Rules di `database.rules.json` memakai `auth != null`. Untuk produksi,
   ganti rules dengan validasi kepemilikan room + batas rate event.
4. **Project settings → Your apps → Android**, package
   `com.satria.indostrike`, lalu unduh `google-services.json`.
5. Taruh di `android/app/google-services.json`. File ini **ada di `.gitignore`**
   dan tidak boleh di-commit. Contoh ada di
   `android/app/google-services.json.example`.
6. (Opsional, disarankan untuk database regional) kirim URL lewat environment,
   **bukan hardcode**:
   ```bash
   flutter run --dart-define=FIREBASE_DATABASE_URL=https://PROJECT-default-rtdb.asia-southeast1.firebasedatabase.app
   ```
   Tanpa ini, `Firebase.initializeApp()` membaca `firebase_url` dari
   `google-services.json`.
7. Terapkan security rules:
   ```bash
   npm install -g firebase-tools
   firebase login
   firebase deploy --only database --project indostrike-37a8f
   ```

> **Keamanan:** tidak ada token / API key yang ditulis di kode. Semua kredensial
> berasal dari `google-services.json`, `--dart-define`, atau GitHub Secrets.
> Jangan pernah commit `github.txt`, `*.jks`, `key.properties`, atau file JSON
> Firebase Anda.

---

## 4. Struktur data di Firebase

```
pemain/                                  ← profil global (path sesuai spesifikasi)
  {playerId}/
    nama: "Satria"                       ← sumber tunggal nama
    avatarColor: "D62828"
    clan: "OSIS GACOR"
    skinId: "sarung_wadimor"             ← kosmetik, TIDAK memengaruhi damage
    hp: 30
    kill: 5
    death: 1
    koin: 120
    lastSeen: 1765000000000

rooms/
  {KODE}/
    code: "A7K2M"
    hostId: "{playerId}"
    mode: "ffa" | "battle_royale_sarung" | "capture_the_galon" | "team_deathmatch"
    state: "lobby" | "kalibrasi" | "main" | "selesai"
    weather: "cerah" | "hujan" | "panas"
    maxPlayers: 12
    createdAt: <server timestamp>
    matchEndsAt: <server timestamp>
    shrinkRadius: 8.4
    redScore: 2
    blueScore: 1
    origin: {x,y,z}                      ← titik kalibrasi (referensi bersama)
    originYaw: 0.42
    winnerId: "{playerId}"
    players/
      {playerId}/
        nama, avatarColor, clan, team, ready, isHost, hp, alive
        x, y, z, yaw, lastSeen           ← pose 10 Hz, ~60 byte per update
    nameLocks/                           ← transaksi anti nama kembar
      {playerId}: {nama, playerId}
    cooldowns/                           ← timestamp server anti-spam
      {playerId}/{weaponId}: 1765000000000
    hitClaims/                           ← dedup satu hit per proyektil
      {projectileId}: {targetId, at}
    events/                              ← JSON event kecil, di-trim host tiap match
      {pushId}/
        type: "throw" | "damage" | "hp_update" | "sfx" |
              "leaderboard_update" | "kill" | "drop_box" | ...
        ts: <ServerValue.timestamp>
        ...payload
    leaderboard/
      0: {playerId, name, kill, death, team}
      1: ...
    dropBoxes/
      {boxId}: {weaponId, position, spawnedAt, claimedBy}
    voiceSignals/                        ← WebRTC signaling SAJA, bukan audio
      {playerId}/{pushId}: {from, kind, sdp, type, candidate, ts}
```

Contoh event lain:

```json
{ "type": "damage", "targetId": "p2", "damage": 70, "weaponId": "galon",
  "attackerId": "p1", "attackerName": "Satria", "position": {"x":1,"y":0,"z":2} }

{ "type": "hp_update", "playerId": "p2", "hp": 30 }

{ "type": "sfx", "sfxId": "galon_explosion",
  "position": {"x":1,"y":0,"z":2}, "volume": 1.0 }

{ "type": "leaderboard_update",
  "players": [{"name":"Satria","kill":5,"death":1}] }
```

---

## 5. Jalankan & build lokal

```bash
flutter pub get
flutter analyze
flutter test

# Debug di HP (AR butuh perangkat nyata, bukan emulator)
flutter run --dart-define=FIREBASE_DATABASE_URL=[ISI URL RTDB ANDA]

# APK release universal ARM, signed
# 1) buat keystore:
keytool -genkey -v -keystore android/app/release.jks -keyalias indostrike \
  -keyalg RSA -keysize 2048 -validity 10000
# 2) isi android/key.properties (sudah di .gitignore):
#    storeFile=app/release.jks
#    storePassword=[ISI DI GITHUB SECRETS]
#    keyAlias=indostrike
#    keyPassword=[ISI DI GITHUB SECRETS]
flutter build apk --release \
  --dart-define=FIREBASE_DATABASE_URL=[ISI URL RTDB ANDA]
```

Hasil: `build/app/outputs/flutter-apk/app-release.apk`.
`android/app/build.gradle` memaksa `abiFilters "armeabi-v7a", "arm64-v8a"`
dan `minSdk 26`, jadi satu APK bisa dipasang di ARM 32-bit maupun 64-bit.

Cek isi ABI:
```bash
unzip -l build/app/outputs/flutter-apk/app-release.apk | grep 'lib/'
```

---

## 6. Build APK lewat GitHub Actions

Workflow: [`.github/workflows/build-apk.yml`](.github/workflows/build-apk.yml)
jalan di `push` ke `main`, tag `v*`, atau `workflow_dispatch`.

Buka **Settings → Secrets and variables → Actions → New repository secret**:

| Secret | Isi |
| --- | --- |
| `GOOGLE_SERVICES_JSON` | isi mentah `google-services.json` → `[ISI DI GITHUB SECRETS]` |
| `FIREBASE_DATABASE_URL` | URL RTDB regional → `[ISI DI GITHUB SECRETS]` |
| `ANDROID_KEYSTORE_BASE64` | `base64 -w0 android/app/release.jks` → `[ISI DI GITHUB SECRETS]` |
| `ANDROID_KEYSTORE_PASSWORD` | password keystore → `[ISI DI GITHUB SECRETS]` |
| `ANDROID_KEY_ALIAS` | alias key → `[ISI DI GITHUB SECRETS]` |
| `ANDROID_KEY_PASSWORD` | password key → `[ISI DI GITHUB SECRETS]` |

`GITHUB_TOKEN` disediakan otomatis oleh Actions untuk menempelkan APK ke rilis.
Kalau keystore kosong, workflow tetap build dengan debug signing dan memberi
peringatan — tidak ada secret yang di-hardcode.

### Repo aktif & unduh APK

Repo aktif: **<https://github.com/satriabackupzxdeployz/indostrike>**.
GitHub Actions sudah diaktifkan (`enabled: true`, `allowed_actions: all`),
workflow `build-apk.yml` berstatus **active**, dan 6 secret di atas sudah
diisi lewat API. Push ke `main` atau tag `v*` menjalankan build; khusus tag,
workflow otomatis menempelkan APK universal ke GitHub Release.

Unduh APK terbaru di:
<https://github.com/satriabackupzxdeployz/indostrike/releases/latest>

#### Yang berubah di v1.0.1

- **Gas FFA sekarang** langsung masuk room umum, nggak usah bikin kode dulu.
  Room-nya ganti tiap 10 menit dan dibedain per zona waktu — ini bukan GPS,
  cuma biar pemain yang buka barengan gampang ketemu.
- Bikin / gabung room dikasih waktu 6 detik. Kalau nggak nyambung, keluar
  pesan, bisa coba lagi, atau main latihan offline. Nggak ada spinner abadi.
- Tampilan kertas folio, lakban, stiker, catatan tangan. Copy di HUD, settings,
  skin shop, result, kalibrasi, dan kill cam dirapikan biar nggak kaku.

`database.rules.json` sengaja dibuka untuk prototipe tanpa login. Kalau mau
dipakai ramai-ramai beneran, kunci lagi pakai Anonymous Auth dan validasi
yang lebih ketat.

Kalau suatu saat akun kena pembatasan Actions lagi, pesan
`HTTP 422: Actions has been disabled for this user` berarti blokir tingkat
akun, bukan salah YAML. Cek <https://github.com/settings/billing> →
**Budgets and alerts**; draft tiket Support generik ada di
[`docs/GITHUB_SUPPORT_TICKET.md`](docs/GITHUB_SUPPORT_TICKET.md).

Urutan job: checkout → Java 21 → Flutter → tulis config dari secret →
generate aset → `pub get` → `analyze` → `test` → `flutter build apk` →
verifikasi kedua ABI → upload artefak → (kalau tag) attach ke GitHub Release.

---

## 7. Cara main & kalibrasi AR

1. Daftar nama (maks 12 karakter) + pilih warna avatar → **Oke, gas!**
2. Paling cepat: pencet **Gas FFA sekarang**. Kamu langsung masuk room umum,
   tinggal nunggu pemain lain yang pencet tombol sama dalam jendela 10 menit
   dan zona waktu yang sama. Begit ada pemain kedua, match jalan sendiri.
   Kalau sinyal lagi rewel, ada tombol **Main latihan dulu** supaya
   nggak cuma muter-muter loading.
3. Cara lama tetap ada: **Bikin room** terus kasih kode 5 huruf ke temen,
   atau **Punya kode?** buat masuk. Semua tekan **Siap!**, host tekan **Gas mulai!**.
4. **Kalibrasi (penting):** semua pemain arahkan kamera ke lantai, lalu tap
   **titik fisik yang sama** dan hadapkan HP ke arah yang sama. Tanpa ini,
   tiap HP punya origin sendiri-sendiri dan galon akan mendarat di tempat beda.
5. Main: jalan beneran, ngintip dari balik tiang, arah crosshair ke musuh,
   tekan **LEMPAR**. Geser senjata di wheel bawah, lihat cooldown bar.
6. Tombol trophy / **SKOR** = siapa paling rajin. Tombol **BICARA** = push-to-talk,
   `MAMA!` / `TERIAK` = teriakan cepat yang terdengar di semua HP.

Tips biar HP tidak panas: matikan aplikasi berat lain, main di tempat teduh,
dan pakai `Atur-atur → Paksa lapangan 3D` kalau AR mulai drop frame.
Renderer native sengaja tanpa post-processing, mesh ≤ beberapa ratus segitiga,
dan partikel dibatasi 36 burst aktif.

---

## 8. Cara ganti model 3D

Lihat juga [`docs/ASSET_REFERENCES.md`](docs/ASSET_REFERENCES.md).

1. Buat/unduh model low-poly **glTF 2.0 binary `.glb`** (Blender, TripoSG,
   Meshy, atau `python3 tool/generate_models.py`). Y up, satuan meter,
   ≤ 1500 triangle per objek, tekstur ≤ 512 px.
2. Timpa `assets/models/<nama>.glb`. Nama diambil dari `Weapon.modelAsset`
   di `lib/game/weapons/weapon_catalog.dart`.
3. Objek yang **bergerak** dirender native oleh `Meshes.kt` supaya tidak ada
   biaya parse GLB per frame. Tambahkan bentuk baru di `buildMeshes()` dan
   sesuaikan `Weapon.shape`.
4. Tangan FPS ada di `assets/models/hands_left.glb` / `hands_right.glb`;
   grip tiap senjata di `lib/game/first_person_hands/hands_state.dart`.
5. `flutter pub get && flutter run`.

---

## 9. Cara tambah senjata baru

Satu senjata = satu entri `Weapon` di
`lib/game/weapons/weapon_catalog.dart`, ditambahkan ke `standard` (atau `secret`):

```dart
static const Weapon teko = Weapon(
  id: 'teko',
  name: 'Teko',
  damage: 40,
  cooldownMs: 1800,          // wajib > 0, anti-spam
  speed: 18,
  range: 15,
  gravityScale: 1,
  bounce: 0.3,
  splashRadius: 0,           // > 0 = ledakan area
  splashDamage: 0,
  projectileCount: 1,        // > 1 = shotgun
  spread: 0,
  shape: 'ember',            // harus ada di Meshes.kt buildMeshes()
  color: [0.9, 0.6, 0.2, 1],
  throwSfxId: 'teko_throw',
  hitSfxId: 'teko_hit',
  vfxId: 'percikan_air',     // preset di lib/game/vfx/vfx_presets.dart
  modelAsset: 'assets/models/ember.glb',
  handGrip: 'two',
  description: 'Byur!',
);
```

Lalu:
- tambah preset VFX di `lib/game/vfx/vfx_presets.dart` kalau mau efek baru;
- tambah dua file SFX + entri `SfxCatalog.files` (lihat bagian 10);
- tambah `shape` di `ArView.buildMeshes()` kalau bentuknya baru;
- (opsional) tambah `HandsGrip` di `hands_state.dart` biar pegangan tangan beda.

Cooldown otomatis divalidasi client **dan** server karena
`validateAndStampThrow()` memakai `Weapon.cooldownMs`. Tidak ada perubahan
lain di Firebase.

---

## 10. Cara tambah SFX baru

1. Buat file `assets/audio/nama_sfx.mp3` (mono 22.05 kHz disarankan, < 200 KB).
   Atau tambahkan resep di `build_sfx()` dalam `tool/generate_assets.py` lalu
   jalankan `python3 tool/generate_assets.py` — generator akan menolak kalau
   ada entri katalog yang belum punya resep.
2. Daftarkan di `SfxCatalog.files` (`lib/services/audio_service.dart`):
   ```dart
   'teko_hit': 'teko_hit.mp3',
   ```
3. Panggil lokal: `audio.play('teko_hit', position: posisi3D)`.
4. Supaya **terdengar di HP lain**, kirim event:
   ```dart
   await firebase.sendEvent(code, GameEvent.sfx('teko_hit',
       position: posisi3D, senderId: me.id));
   ```
   Semua HP lain memutar file lokalnya dengan volume + pan 3D otomatis.
   `senderId` dipakai supaya HP pengirim tidak memutar dua kali.
5. Untuk cuaca/ambient loop, daftarkan juga di `AudioService.startAmbient()`.

> Klip suara di repo ini **original**, disintesis dari nol (noise, sweep,
> resonator formant). Tidak ada audio pihak ketiga dan tidak ada ketergantungan
> pada layanan TTS online. Silakan ganti dengan rekaman sendiri / CC0 dari
> [Freesound](https://freesound.org) asal lisensinya dicatat di
> `docs/ASSET_REFERENCES.md`.

---

## 11. Daftar senjata

| Senjata | Damage | Cooldown | Catatan |
| --- | --- | --- | --- |
| Sarung | 20 | 0,8 dtk | kain berputar, "wussh!" / "buk!" |
| Sendal Jepit | 50 (headshot 75) | 1,5 dtk | sniper, trail, "PLAK!" |
| Bom Galon | 70 + area 30 | 8 dtk | ledakan air, anti-spam |
| Sapu Lidi | 100 | 15 dtk | ultimate, sapuan besar |
| Sapu Shotgun | 5 × 15 | 4 dtk | sebaran lidi |
| Ember | 30 | 1 dtk | "TENG!" |
| Gayung | 25 | 0,7 dtk | "tok!" |
| Panci | 45 | 2 dtk | "TENG! TENG!" |
| Botol Kecap | 35 | 1,2 dtk | "kraak!" |
| Karet Gelang | 10 | 0,3 dtk | rapid fire, "twing!" |
| Bantal Guling | 15 | 1 dtk | bulu beterbangan, "puk!" |
| Sandal Jepit Emas | 200 | 6 dtk | **drop box** |
| Galon Raksasa | 120 + area 90 | 12 dtk | **drop box**, ledakan segede lapangan |
| ULTI EMAK | 10 × 35 | ultimate bar | hujan 10 sendal ke segala arah |

Combo sendal + sarung + galon dalam 3 detik = **"COMBO x3! GILA!"**, damage 2×.

---

## 12. Mode game

| Mode | Aturan |
| --- | --- |
| Free For All | semua lawan semua, kill terbanyak |
| Battle Royale Sarung | 10–12 pemain, lingkaran merah mengecil di dunia nyata |
| Capture The Galon | Merah vs Biru, culik galon musuh ke base sendiri |
| Team Deathmatch | 2 tim, 5 menit, kill terbanyak |

Cuaca dinamis (hujan bikin galon licin, panas bikin silau) berubah tiap 90 detik
oleh host lewat event `weather`. Skin, emote, clan, dan koin **murni kosmetik**;
koin hanya dari menang.

---

## 13. Struktur folder

```
lib/
  main.dart, app.dart
  core/                 constants, tema, service locator, outcome, formatter
  models/               player, room, weapon, game_event, projectile_state,
                        ar_frame, leaderboard, hit_info, cosmetics, ...
  services/
    firebase_service.dart      ← RTDB: room, event, cooldown, HP, leaderboard
    audio_service.dart         ← SFX lokal + spatial audio
    storage_service.dart       ← SharedPreferences
    ar_session_service.dart    ← MethodChannel/EventChannel ke ARCore
    voice_chat_service.dart    ← WebRTC P2P + signaling JSON
    cooldown_service.dart, haptics_service.dart, replay_service.dart
    match_controller.dart      ← orkestrator game (ChangeNotifier)
  game/
    indo_strike_game.dart      ← FlameGame transparan untuk VFX
    weapons/                   katalog, physics, combo, ultimate, drop box
    vfx/                       particle system runtime + preset
    first_person_hands/        state animasi & grip tiap senjata
    ar/                        PlatformView, anchor, proyeksi billboard,
                               shared origin, fallback world 3D
    systems/                   rules 4 mode, respawn, hit effects
  ui/                          daftar nama, menu, lobby, setting, skin, game
    hud/                       crosshair, HP bar, billboard, cooldown, wheel,
                               kill feed, leaderboard, hit effects, joystick,
                               kill cam, podium, kalibrasi, cuaca
android/app/src/main/kotlin/com/satria/indostrike/
  MainActivity.kt, ArViewFactory.kt, ArView.kt, BackgroundRenderer.kt,
  Meshes.kt, GlUtil.kt, ArSupport.kt
assets/audio/  assets/models/  assets/images/
tool/generate_assets.py  tool/generate_models.py
.github/workflows/build-apk.yml
database.rules.json  firebase.json  docs/
```

---

## 14. Catatan teknis & batasan yang jujur

- **AR Foundation itu milik Unity.** Untuk Flutter/Android padanannya adalah
  **ARCore SDK native** yang dipakai di sini. Flame dipakai untuk layer VFX 2D
  di atas world AR, bukan untuk menggambar world 3D — kalau world-nya dirender
  Flame, itu bukan lagi "kamera sebagai map".
- **Cloud Anchors tidak dipakai** (butuh ARCore API cloud + kuota). Kalibrasi
  shared-origin mengandalkan semua pemain mengetuk titik fisik yang sama.
  Akurasinya seakurat ketukan & kualitas tracking ARCore di ruangan itu.
- **Damage dilaporkan oleh klien korban.** Ini ringan dan cocok untuk main
  bareng teman, tapi bukan anti-cheat kompetitif. Untuk turnamen, pindahkan
  `applyDamage()` ke Cloud Function dengan validasi jarak & kecepatan.
- **Voice chat** butuh STUN publik; di jaringan sekolah yang memblokir UDP,
  PTT bisa gagal. Teriakan cepat (event `sfx`) tetap selalu jalan.
- Proyek ini diverifikasi dengan `flutter pub get`, `flutter analyze`
  (**No issues found**), dan `flutter test`. Build APK release memerlukan
  Android SDK + keystore milik Anda; workflow CI menyiapkannya otomatis.
- `package:flutter/material.dart` ditandai deprecated oleh Flutter 3.50 demi
  `material_ui`, tapi masih stabil dan dipakai agar kompatibel dengan Flutter
  3.2x–3.5x. Info deprecated dimatikan di `analysis_options.yaml`.
- **Tidak ada** daily mission, battle pass, iklan, top-up, atau skin ber-stat.

Selamat main. Jangan lupa: kalau Emak teriak "WOY! JANGAN MAIN GALON!",
itu berarti galonnya udah melayang. 🇮🇩
