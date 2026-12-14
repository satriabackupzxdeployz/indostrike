# Draft tiket GitHub Support — Actions tidak bisa jalan

Kirim lewat <https://support.github.com/contact> saat login sebagai `satriaxdev`.

**Subject:** HTTP 422 "Actions has been disabled for this user" pada repo publik baru

**Body:**

```
Hi GitHub Support,

Saya tidak bisa menjalankan GitHub Actions pada repo publik baru saya:

  Username : satriaxdev
  Repo     : https://github.com/satriaxdev/indostike
  Workflow : https://github.com/satriaxdev/indostike/blob/main/.github/workflows/build-apk.yml
  Branch   : main
  Tag      : v1.0.0
  Waktu    : 2026-12-14 14:22 UTC (percobaan dispatch / push)

Gejala:
  - GET /repos/satriaxdev/indostike/actions/permissions
    -> {"enabled": true, "allowed_actions": "all"}
  - GET /repos/satriaxdev/indostike/actions/workflows
    -> workflow "Build APK Release Universal" state = active
  - POST /repos/satriaxdev/indostike/actions/workflows/{id}/dispatches
    -> HTTP 422: "Actions has been disabled for this user."
  - Push ke main dan push tag v1.0.0 juga tidak membuat workflow run.
  - GET /repos/satriaxdev/indostike/actions/runs -> total_count = 0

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
   <https://github.com/satriaxdev/indostike/actions/workflows/build-apk.yml>
   → **Run workflow** → `release`.
