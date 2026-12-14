# Arsitektur Indo Strike

Dokumen ini menjelaskan keputusan desain sebelum kode ditulis, dan jadi peta
buat siapa pun yang mau memodifikasi game.

## 0. Keputusan platform

| Kebutuhan | Realita | Keputusan |
| --- | --- | --- |
| "AR Foundation" | AR Foundation adalah paket **Unity** | Pakai **ARCore SDK native** (`com.google.ar:core`) lewat `PlatformView` Kotlin |
| "Flutter + Flame" | Flame itu engine 2D | Flame = layer VFX/HUD transparan; world 3D = OpenGL ES di native |
| Kamera = map | Dua konsumen kamera bisa konflik | ARCore memegang kamera sendirian; plugin `camera` sengaja **tidak** dipakai |
| Banyak pemain 1 dunia | Cloud Anchors butuh API cloud berbayar/kuota | Kalibrasi **shared origin** lokal (tap titik fisik bersama) |
| "Jangan kirim audio" + voice chat | Voice chat butuh transport media | WebRTC P2P; RTDB **hanya** signaling JSON |

Urutan layer saat main (dari belakang ke depan):

```
[FallbackWorldView]  ← cuma kalau ARCore tidak ada
[ArCameraView]       ← GLSurfaceView: feed kamera belakang + mesh 3D + tangan FPS
[GameWidget]         ← Flame transparan: partikel ledakan, confetti, flash
[WeatherOverlay]     ← hujan / silau
[EnemyBillboards]    ← nama + HP bar, diproyeksikan dari koordinat 3D
[HUD + hit effects]  ← crosshair, cooldown, wheel, kill feed, leaderboard
[Overlay state]      ← kalibrasi, kill cam, death, podium
```

`PlatformViewLink` + `AndroidViewSurface` dipakai karena *Virtual Display*
tidak bisa merender `GLSurfaceView` kamera dengan benar (hybrid composition).

## 1. Identitas & pendaftaran nama

```
main() → configureServices() → IndoStrikeApp
       → StorageService.hasRegisteredName
           false → NameRegistrationScreen  ("Siapa Nama Kamu?")
           true  → MainMenuScreen         (ada tombol Ganti Nama di Setting)
```

`saveIdentity()` menulis `playerId` (UUID v4), `nama` (≤ 12 karakter), dan warna
avatar ke `SharedPreferences`. Bersamaan, `saveProfile()` menulis
`pemain/{playerId}` ke RTDB — termasuk `pemain/{playerId}/nama` sesuai spesifikasi.

Saat join room, `_reserveName()` menjalankan **satu transaksi** pada
`rooms/{code}/nameLocks`. Transaksi membaca semua nama yang sudah dikunci,
mengabaikan entri milik sendiri, lalu menambahkan `_2`, `_3`, ... sampai unik
(dengan pemotongan supaya tetap ≤ 12 karakter). Karena transaksi RTDB
dijalankan ulang otomatis saat konflik, dua pemain bernama "Satria" yang join
bareng tidak akan sama persis.

`GameScope` (`InheritedNotifier`) menyimpan satu `MatchController` untuk seluruh
aplikasi, sehingga nama dan state match tidak hilang saat pindah screen.

## 2. Sistem koordinat dunia bersama

ARCore memberi pose dalam koordinat **lokal per HP** (origin = posisi HP saat
session dimulai). Supaya 12 HP melihat galon di tempat yang sama, dipakai
kalibrasi 1 titik + 1 arah:

1. Host mengetuk satu titik fisik (misal ujung garis lapangan) →
   `ArSessionService.hitTest()` → `ArView` menjalankan `frame.hitTest()` pada
   bidang ARCore, hasilnya `{x,y,z}` lokal.
2. Semua pemain mengetuk **titik fisik yang sama** dan menghadap arah yang sama.
3. `setOrigin(localPoint, yaw)` menyimpan origin + rotasi di native. Transformasi:

```
local  = originLocal + R_y(yaw) · shared
shared = R_y(-yaw) · (local - originLocal)
```

`ArView.onDrawFrame()` memanggil `sharedToLocal()` untuk tiap anchor sebelum
menggambar, dan `localToShared()` / `rotateVectorToShared()` sebelum mengirim
pose kamera ke Dart. Hasilnya semua event `position` berada di satu frame
koordinat bersama tanpa layanan cloud.

`ArView` juga mengirim `viewProjection` (16 float), posisi kamera, vektor
`forward` dan `right` lewat `EventChannel` 20 Hz. Dart memakainya untuk:

- `ArFrame.project()` → billboard nama/HP menempel di kepala musuh;
- `ArFrame.billboardScale()` → `2.4 / (jarak + 1.2)`, di-clamp 0.35–1.6;
- `ArFrame.directionDegrees()` → panah arah serangan;
- `AudioService` → gain jarak dan pan stereo;
- `MatchController._throwOrigin()` / `_throwVelocity()` → arah lemparan
  mengikuti crosshair di dunia nyata.

## 3. Event throw & simulasi deterministik

```
[HP Satria]  aim → throwWeapon()
   ├─ CooldownService.canFire()             (lokal, instan)
   ├─ FirebaseService.validateAndStampThrow()  (transaksi + timestamp server)
   ├─ GameEvent.throwWeapon(...)
   │     ├─ rooms/{code}/events/{pushId}   ← SATU JSON kecil
   │     └─ GameEvent.sfx(throwSfxId)      ← SATU JSON kecil
   ├─ ProjectileSimulator.spawnFromEvent() (lokal, tanpa tunggu round-trip)
   ├─ HandsController.throwNow()           (animasi viewmodel native)
   └─ AudioService.play(throwSfxId)        (file lokal)

[HP Rizky / semua HP] eventsStream.onChildAdded
   ├─ ProjectileSimulator.spawnFromEvent()
   ├─ VfxPresets.build(trail) → Flame particles
   └─ AudioService.playFromEvent(sfx) → file lokal + gain/pan 3D
```

`eventsStream` memakai `orderByChild('ts').startAt(serverNow - 5 detik)` supaya
pemain yang baru join tidak memutar ulang VFX lama. Host memanggil `trimEvents()`
di akhir match.

`ProjectileState.step()` = integrasi semi-implicit Euler:

```
v ← v + (0, -9.81 · gravityScale, 0) · dt
p ← p + v · dt
kalau p.y ≤ 0  →  pantul: v.y ← -v.y · bounce, v.xz *= 0.82 · slipperiness
```

`slipperiness` berubah saat hujan. Ledakan terjadi saat proyektil meledak,
jatuh 3×, atau melewati `range`. Shotgun/ULTI EMAK membuat N proyektil dengan
`spread` yang sama di semua HP.

## 4. Siapa yang berhak bilang "kena"

Semua HP mensimulasikan semua proyektil, tapi **`ProjectileSimulator.step()`
hanya menguji tabrakan dengan hitbox pemain LOKAL**. Jadi cuma HP korban yang
mengirim `damage`. Ini menghindari 12 klien melaporkan hit yang sama.

```
korban: onLocalHit
   ├─ claimProjectileHit(projectileId)  → transaksi, 1 projectile = 1 hit
   ├─ applyDamage()                    → transaksi pada pemain/{id}/hp
   │     ├─ kirim hp_update
   │     └─ kalau HP 0: kill+ / death+ , alive=false
   ├─ 6 efek lokal: vignette, splatter, shake, haptic, panah, SFX
   ├─ event damage  (VFX + kill feed di HP lain)
   ├─ event sfx     (suara "PLAK!" terdengar di HP pelempar)
   └─ kalau mati: event kill (kill cam, slow motion, "KILL! +100")
```

Konsekuensi: ini bukan anti-cheat kompetitif. Untuk itu pindahkan
`applyDamage()` ke Cloud Function. Untuk main di sekolah/halaman rumah, model
ini jauh lebih ringan dan responsif.

## 5. Sinkronisasi VFX & SFX

`GameEvent.sfx` tidak membawa audio, cuma `sfxId`, `position`, `volume`, dan
`ts` (timestamp server). Tiap HP punya `SfxCatalog.files` → `assets/audio/`.

```
gain  = 1 / (1 + 0.11 · jarak²)        → musuh jauh pelan
pan   = (posisi - kamera) · vektorKanan → kiri/kanan
delay = max(0, ts + 60 - serverNow)    → kompensasi latency lintas HP
```

`serverNow` memakai offset dari `.info/serverTimeOffset`, jadi jam klien yang
ngaco tidak bikin suara telat. Pengirim melewati event `sfx`-nya sendiri
(`senderId == me.id`) karena sudah memutar versi lokal, sehingga tidak dobel.

Ledakan galon = 4 burst partikel sekaligus (api, asap, tetesan air, shockwave
ring) + `ScreenFlash` + camera shake. Semua runtime, bukan video/sprite sheet.

## 6. Cooldown

| Lapis | Lokasi | Fungsi |
| --- | --- | --- |
| 1 | `CooldownService` | timer 50 ms, bar UI, tombol abu-abu, timer detik, toast |
| 2 | `validateAndStampThrow()` | transaksi RTDB pada `cooldowns/{playerId}/{weaponId}` dengan timestamp server |
| 3 | `database.rules.json` | `.validate` membatasi bentuk data cooldown |

Toleransi 150 ms dipakai untuk menyerap jitter jaringan; tetap tidak mungkin
melempar galon dua kali dalam 8 detik walau APK di-patch.

## 7. HP bar, leaderboard, efek kena hit

- `pemain/{id}/hp` → `hpStream` + `hp_update` event → `_onHp()`.
- `HealthBar`: hijau 70–100, kuning 30–69, merah berkedip 1–29; lebar
  dianimasikan 260 ms; angka `-damage` melayang 0.3 detik.
- HP 0 → bar hilang (`isAlive == false`), kamera jatuh, death overlay,
  respawn 3 detik lewat `RespawnSystem`.
- Kill cam = `ReplayService`, ring buffer 3 detik pose tiap pemain (dari
  `memberStream` 10 Hz), diputar dari POV pembunuh.
- Slow motion kill: `IndoStrikeGame.timeScale = 0.28` selama 500 ms saat kill
  jarak ≥ 8 m dengan galon/sendal, lalu balik normal + "DUAR!".
- Leaderboard: `GameModeRules.standings()` → `publishLeaderboard()` →
  `rooms/{code}/leaderboard` → `LeaderboardPanel` (trophy) + podium akhir.
  Gelar: #1 `RAJA SENDAL`, #2 `TUKANG GALON`.

## 8. Mode, combo, ultimate, drop box, cuaca

`GameModeRules.forMode()` mengembalikan aturan FFA / BR / CTG / TDM.
`MatchController._tickMatch()` (1 Hz, host) menjalankan `rules.tick()`:
BR menyusutkan `shrinkRadius` yang dikirim ke native untuk digambar sebagai
lingkaran merah di lantai; CTG mendeteksi pemain di base musuh/base sendiri;
TDM berhenti di 5 menit.

- `ComboTracker`: sendal + sarung + galon dalam 3 detik → multiplier 2 selama
  3 detik + event `combo` + "COMBO x3! GILA!".
- `UltimateController`: +18 saat nge-hit, +10 saat kena hit, penuh = ULTI EMAK
  10 sendal ke segala arah.
- `DropBoxController`: host spawn tiap 60 detik di titik acak; klaim diamankan
  transaksi `claimedBy` supaya cuma satu pemain yang dapat.
- Cuaca diganti host tiap 90 detik lewat event `weather`; `WeatherOverlay`
  menggambar hujan/silau, `AudioService.startAmbient()` mengganti loop.

## 9. Performa & termal

- Tidak ada post-processing, shadow map, atau PBR di renderer native:
  satu shader warna + diffuse konstan, mesh ratusan segitiga.
- Kamera background memakai texture OES standar ARCore (tanpa salinan frame).
- Event channel 20 Hz, pose publish 10 Hz, event trim otomatis di akhir match.
- Partikel Flame dibatasi 36 burst aktif; `setQuality(0/1/2)` menurunkan
  detail ring & spin.
- `WakelockPlus` menyalakan layar, `ArView.pause()/resume()` mengikuti
  `AppLifecycleState` supaya kamera mati saat app di-background.

## 10. Yang sengaja TIDAK ada

Daily mission, battle pass, energi, loot box berbayar, iklan, top-up uang asli,
skin yang menambah damage, dan pengiriman media antar HP. Koin hanya dari
menang dan hanya untuk kosmetik.
