# Draft tiket GitHub Support — Actions tidak bisa jalan

Kirim lewat <https://support.github.com/contact> saat login sebagai pemilik
repo. Ganti `<OWNER>` dan `<REPO>` sesuai repo aktif, misalnya
`satriabackupzxdeployz/indostrike`.

**Subject:** HTTP 422 "Actions has been disabled for this user" pada repo <OWNER>/<REPO>

**Body:**

```
Hi GitHub Support,

Saya tidak bisa menjalankan GitHub Actions pada repo saya:

  Username : <OWNER>
  Repo     : https://github.com/<OWNER>/<REPO>
  Workflow : https://github.com/<OWNER>/<REPO>/blob/main/.github/workflows/build-apk.yml
  Branch   : main
  Tag      : v1.0.0
  Waktu    : <isi timestamp UTC percobaan dispatch / push>

Gejala:
  - GET /repos/<OWNER>/<REPO>/actions/permissions
    -> {"enabled": true, "allowed_actions": "all"}
  - GET /repos/<OWNER>/<REPO>/actions/workflows
    -> workflow "Build APK Release Universal" state = active
  - POST /repos/<OWNER>/<REPO>/actions/workflows/{id}/dispatches
    -> HTTP 422: "Actions has been disabled for this user."
  - Push ke main dan push tag v1.0.0 juga tidak membuat workflow run.
  - GET /repos/<OWNER>/<REPO>/actions/runs -> total_count = 0

Token yang dipakai punya scope repo + workflow, dan repo Actions sudah
di-enable. Karena pesan error ini disebut sebagai GitHub-controlled disabled
state di dokumentasi "Managing GitHub Actions settings for a repository",
mohon diperiksa apakah ada flag/budget tingkat akun yang memblokir Actions
dan mohon diaktifkan kembali.

Terima kasih.
```

## Yang bisa dicek sendiri dulu

1. <https://github.com/settings/billing> → **Budgets and alerts**.
2. Kalau ada budget `Actions` nominal `$0` dengan opsi
   **Stop usage when budget limit is reached**, edit ke nominal wajar atau
   matikan opsi stop-nya.
3. Pastikan metode pembayaran valid kalau kuota gratis sudah habis.
4. Setelah itu coba lagi:
   <https://github.com/<OWNER>/<REPO>/actions/workflows/build-apk.yml>
   → **Run workflow** → `release`.
