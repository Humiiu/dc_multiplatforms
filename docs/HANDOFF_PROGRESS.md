# Handoff Progress & Sisa Pekerjaan — Dian Catering

> **Dokumen ini adalah titik lanjut utama untuk AI maupun pengembang di perangkat lain.**  
> Terakhir diperbarui: **10 Desember 2026** | Branch: `master` | Repo: `https://github.com/Humiiu/dc_multiplatforms`

---

## 1. Status Terakhir (Ringkas)

Seluruh **Aplikasi Member (Android + Web PWA)**, **Web Admin Operasional (Tahap 1–4)**, **Dashboard Super Owner + 3 Role + Audit Log (Tahap 5)**, dan **perbaikan upload foto tanpa Firebase Storage** sudah **SELESAI** dan lulus verifikasi penuh:

- `flutter analyze --no-pub`: **0 issues**
- `flutter test`: **77/77 tests passed**
- `flutter build web`: **sukses** (`build/web`)
- Firebase RTDB Security Rules (`database.rules.json`): **sudah ter-deploy & aktif** di instance `dc-prototype-1-117ab-default-rtdb` (project `dc-prototype-1-117ab`).

---

## 2. Arsitektur & Fitur yang Sudah Selesai

### A. Sistem 3 Role (`lib/models/user.dart`, `lib/providers/admin_provider.dart`, `lib/router.dart`)
- **`user` (Member / Siswa)** → login diarahkan ke `/home` (diblokir dari `/admin/*` & `/owner/*`).
- **`admin` (Admin Dapur / Karyawan)** → login diarahkan ke `/admin/overview` (hanya melihat 4 menu operasional; diblokir di router & RTDB Rules dari `/owner/*`, `/expenses`, baca `/audit_logs`, dan `/settings/ownerAuth`).
- **`owner` (Super Owner)** → login diarahkan langsung ke **`/owner/finance`** (Dashboard Super Owner sendiri), dilengkapi pintasan cepat ke **Dashboard Dapur** (`/admin/overview`) dan **Tampilan Member** (`/home`).

### B. Aplikasi & Web Member (`/home`, `/order`, `/checkout`, `/history`, `/profile`)
- **Mobile (`< 900px`)**: 100% identik dengan aplikasi Android final (bottom nav 64dp, Home carousel menu + kartu tagihan, Order unslopped dengan kartu horizontal berfoto + rincian lauk + tombol `Confirm Order`, Pay Later dengan batas plafon Rp 100.000 & konfirmasi WA, History 1 baris ringkasan peach + tombol `Pay Now` ke `/checkout`, Profile + edit profil/username/password).
- **Desktop Web (`≥ 900px`)**: Top bar krem hangat `#FFF2E0` + `AppLogo` + tab aktif maroon `#9E003A` + layout 2 kolom di Home & Order.

### C. Web Admin Operasional (`/admin/*`)
- **Shell** (`lib/ui/admin/admin_shell.dart`): Sidebar krem hangat `#FFF2E0` bisa **minimize/maximize** (`248px` ↔ `76px` logo + ikon + tooltip) + badge live jumlah Pending ACC di menu *Pesanan*.
- **Overview** (`lib/ui/admin/admin_overview_page.dart`): Strip 4 metrik (*Porsi hari ini*, *Menunggu ACC*, *Produksi minggu ini*, *Tagihan belum lunas*), grafik bar Senin–Jumat + rekap nampan kelas (`X`/`XI`/`XII`), banner cepat absensi, antrean ACC/Tolak Pay Later + chat WA.
- **Pesanan & Pay Later** (`lib/ui/admin/admin_orders_page.dart` + `manual_order_dialog.dart`): Filter tab (`Semua`, `Pending ACC`, `Belum lunas`, `Lunas`, `Ditolak`), pencarian, filter kelas, aksi **ACC**, **Tolak** *(otomatis mengembalikan plafon hutang `/debts/$uid`)*, **Tandai lunas**, dan **+ Pesanan manual**.
- **Absensi Ambil** (`lib/ui/admin/admin_attendance_page.dart`): Switcher Senin–Jumat, progress bar, rekap nampan interaktif per tingkat, checklist 1-klik real-time (`/attendance/{weekKey}/{day}/{orderId}`), dan *Tandai semua diambil*.
- **Menu Mingguan & Bank Template** (`lib/ui/admin/admin_menu_page.dart`): Edit jadwal aktif Senin–Jumat (`/menus/{day}`, sinkron real-time ke `weeklyMenuProvider`), upload foto menu, **Bank Template Lauk** (`/menu_templates`), *Pasang ke hari*, *Salin 5 menu minggu ini*, dan *Rolling 5 hari*.

### D. Dashboard Super Owner (`/owner/*`)
- **Shell** (`lib/ui/owner/owner_shell.dart`): Sidebar krem hangat `#FFF2E0` collapsible (`252px` ↔ `76px`), pintasan ke *Dashboard dapur* & *Tampilan member*, serta **Kunci Layar Privasi** (desain underline-input minimalis + auto-lock inactivity timer).
- **Finansial** (`lib/ui/owner/owner_finance_page.dart`): Strip 4 metrik (*Omzet*, *Modal belanja*, *Laba bersih & margin*, *Total piutang aktif*), grafik perbandingan 4 minggu (Omzet/Modal/Laba), dan buku kas **Belanja modal dapur** (`/expenses`).
- **Akun & Role** (`lib/ui/owner/owner_users_page.dart`): Daftar semua akun, filter role, pencarian, ubah role (`user` / `admin` / `owner`) langsung dari web *(dengan proteksi agar Owner tidak menurunkan role dirinya sendiri)*.
- **Log Aktivitas** (`lib/ui/owner/owner_logs_page.dart`): Audit Log real-time (`/audit_logs`, *append-only* untuk `admin`, baca eksklusif `owner`) yang otomatis merekam ACC/tolak Pay Later, pelunasan, pesanan manual, ubah/rolling menu, pengeluaran, ubah role, dan ubah pengaturan.
- **Pengaturan & Keamanan** (`lib/ui/owner/owner_settings_page.dart`): Atur WA Admin, harga/box, plafon Pay Later, jam cut-off, durasi auto-lock (`/settings/business`), serta aktifkan/ubah/nonaktifkan password kunci layar Owner (`/settings/ownerAuth`, hash SHA-256 pure-Dart).

### E. Upload Foto Tanpa Firebase Storage (`lib/widgets/smart_image.dart` & `lib/services/image_upload_service.dart`)
- Proyek `dc-prototype-1-117ab` berjalan di **Firebase Spark Plan** (bucket Firebase Storage belum dibuat / HTTP 404).
- Solusi yang dipilih user (**Opsi 1**): Foto menu & profil otomatis diperkecil via `dart:ui` codec dan disimpan sebagai Base64 Data URI (`data:image/...;base64,...`) langsung di RTDB.
- Widget `SmartImage` dipakai di `admin_menu_page.dart`, `home_page.dart`, `order_page.dart`, `profile_page.dart`, dan `edit_profile_page.dart` sehingga mendukung baik Base64 Data URI maupun URL `https://...`.

---

## 3. Sisa Pekerjaan (To-Do untuk Dilanjutkan di Device Lain)

Berikut daftar hal yang masih tersisa (urut dari prioritas terdekat):

1. **Verifikasi Pengujian Manual di Browser & HP**
   - Pastikan akun pemilik (`Humiiu`) di Firebase Console → Realtime Database → `users/<uid>/role` sudah diubah menjadi **`"owner"`** *(sekali saja)* agar saat login langsung masuk ke `/owner/finance`.
   - Tes ulang tombol **Upload foto** di *Tambah template lauk*, *Ubah menu*, dan *Edit Profile* (verifikasi gambar muncul di Web Admin, Home, Order, dan Profile).
   - Tes alur lengkap 3 role (`user` → order Pay Later → `admin` ACC & absensi ambil → `owner` cek Finansial, Log Aktivitas, dan ubah role).

2. **Poles Detail UI/UX Web Admin & Super Owner**
   - User sempat mencatat: *"bagus2, hanya perlu sedikit detail lagi nanti"* pada halaman Overview / Pesanan.
   - **Instruksi untuk AI berikutnya**: Tanyakan langsung ke user detail mana yang ingin dipoles/diubah sebelum mengedit!

3. **Sinkronisasi Dinamis `/settings/business` ke Sisi Member *(Opsional — konfirmasi user dulu)***
   - Saat ini Super Owner sudah bisa mengubah `adminWhatsApp`, `pricePerBox`, `maxPayLaterLimit`, dan `cutoffTime` ke RTDB `/settings/business`.
   - Sisi member (`OrderValidator`, `OrderService`, `AdminWhatsappService`, `OrderPage`, `HomePage`) saat ini masih memakai nilai default statis (`Rp 20.000`, `Rp 100.000`, `21:30 WIB`, `628999107194`).
   - Jika disetujui user, sambungkan `businessSettingsProvider` ke layar member agar perubahan pengaturan oleh Super Owner langsung berlaku ke seluruh member.

4. **Deploy Firebase Hosting *(MANDIRI oleh User — JANGAN jalankan deploy Hosting otomatis!)***
   - User ingin melakukan deploy Hosting sendiri untuk belajar.
   - Karena `firebase.json` dan `.firebaserc` ter-ignore di `.gitignore`, di device baru siapkan kedua file lokal berikut lalu jalankan deploy:
     - `.firebaserc`:
       ```json
       { "projects": { "default": "dc-prototype-1-117ab" } }
       ```
     - `firebase.json`:
       ```json
       {
         "database": { "rules": "database.rules.json" },
         "hosting": {
           "public": "build/web",
           "ignore": ["firebase.json", "**/.*", "**/node_modules/**"],
           "rewrites": [{ "source": "**", "destination": "/index.html" }]
         }
       }
       ```
     - Jalankan: `flutter build web` lalu `npx -y firebase-tools@latest deploy --only hosting`.

5. **Persiapan Rilis Mobile (Jika Web Sudah Live & Stabil)**
   - Konfigurasi signing release Android (`key.jks` + `build.gradle`), build `.aab` / `.apk` release, dan QA akhir di perangkat HP fisik.

---

## 4. Aturan & Preferensi User yang Wajib Diingat AI di Device Lain

- **Baca `AGENTS.md` terlebih dahulu** sebelum mengubah kode (Zero Assumptions, Grill-Me untuk fitur baru, verifikasi `flutter analyze` & `flutter test`, catat progres di `docs/FRONTEND_PROGRESS.md` & `docs/BACKEND_PROGRESS.md`, dan sertakan pengingat command emulator/web setiap selesai revisi).
- **Gaya pesan `git commit`**: Bahasa Indonesia santai/gaul, **huruf kecil semua di awal** (khusus commit message saja; chat tetap rapi & profesional).
- **Bahasa Visual Dian Catering (Anti AI-Slop)**:
  - Kanvas `#FFF8F3`, navigasi krem hangat `#FFF2E0` + garis `#F0D8BE`, menu aktif maroon solid `#9E003A` + `AppLogo`, kartu konten putih **tanpa border tan/wireframe** memakai `AppShadows.cardShadow`, aksen peach `#FFEBCD` / `#FFE3B1`, font **Playfair Display** + **Plus Jakarta Sans**.
  - Hindari ALL-CAPS tracked labels, card-in-card, dan keypad PIN raksasa.
- **Jangan ubah tampilan mobile (`< 900px`) Web Member** agar tetap persis seperti aplikasi Android.
- **Jangan deploy Firebase Hosting secara otomatis** kecuali user memintanya secara eksplisit.

---

## 5. Cara Setup Cepat di Device Baru

```powershell
git pull origin master
flutter pub get
flutter config --enable-web
flutter run -d chrome
```

Log riwayat rinci per tahap tetap tersedia di:
- `docs/FRONTEND_PROGRESS.md` (sampai poin #38)
- `docs/BACKEND_PROGRESS.md` (sampai poin #13)
- `docs/PROJECT_SPEC.md`, `docs/ARCHITECTURE.md`, `docs/DATA_MODEL.md`
