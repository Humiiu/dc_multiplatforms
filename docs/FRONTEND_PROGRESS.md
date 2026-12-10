# Frontend Progress Log

> **Ringkasan status terbaru, sisa pekerjaan, dan panduan handoff antar perangkat / AI**: lihat [`docs/HANDOFF_PROGRESS.md`](HANDOFF_PROGRESS.md).

## 1. Status per halaman

- Login: Selesai untuk mock UI. Masih perlu backend auth real dan validasi form yang sebenarnya.
- Register: Selesai untuk mock UI. Form sudah mencakup nama lengkap, username, kelas, jurusan, nomor telepon, dan password. Belum terhubung ke Firebase/Auth.
- Home: Refined UI high-fidelity diselaraskan dengan referensi desain (`docs/home.png`). Meliputi: `_DebtCard` dengan styling border & corner blob, `_MenuCarousel` (viewportFraction 0.70, tinggi 224 dp, auto-scroll tiap 4 detik memakai `homeMenuItemsProvider` dan kini merender `imageUrl` via `CachedNetworkImage` dengan fallback gradient warm peach), `_RequestCard` dengan icon `_StarTile`, tombol utama `_PrimaryButton`, dan `_OutlinedPill`. Sapaan dinamis via `getRandomGreeting()`.
- Order: Di-unslop penuh (9 pass) dengan tetap menjaga identitas warna brand Dian Catering (kartu warm peach `AppColors.chipBackground`, state terpilih blush `AppColors.selectedPinkAlt` + border maroon `1.2`, badge langkah solid maroon `24×24`, total maroon). Kartu menu horizontal berfoto (`_DayMenuCard`: grid spacing 4px, nested radius `16` − padding `8` → foto `72×72` radius `8`, transisi `AnimatedContainer` 160ms easing `Cubic(0.22, 1, 0.36, 1)`), ketuk foto untuk preview besar (`_showMenuPreviewSheet`), indikator pilih & radio `20×20` sejajar kolom vertikal, `FontFeature.tabularFigures()` pada semua nominal, serta sticky bar bawah (`_OrderStickyBar`) dengan tombol `_OrderConfirmButton` tanpa colored glow. Deskripsi subjudul header di Order, History, dan Profile dihapus agar lebih bersih.
- Checkout: Header TOTAL BILL, kartu QRIS/Virtual Account/E-Wallet dengan state selected, total, dan CTA footer mengikuti design context Figma.
- History: Header, ikon receipt, judul/total terpusat, filter Semua/Sudah Lunas/Belum Lunas, badge status ikon berwarna, baris detail peach, dan CTA Bayar Sekarang diselaraskan ke screenshot referensi.
- Profile: Seluruh halaman diselaraskan dengan bahasa visual Home, Order, History, `docs/login.png`, dan `docs/profile.png`. Kartu profil atas (`_ProfileHeaderCard`) memakai kartu putih tanpa border dengan bayangan lembut & glow peach hangat sudut kanan atas (selaras `_DebtCard` Home), avatar kotak rounded proporsi GoPay `66×66` tanpa ikon kamera overlay, nama Playfair Display bold, nomor HP, `XII · RPL`, dan tautan `Edit Profile`. Aksi form dipisah ke halaman sendiri (`EditProfilePage`, `ChangeUsernamePage`, `ChangePasswordPage`) memakai input underline transparan langsung di atas kanvas `#FFF8F3` ala `login.png`/`regis.png` tanpa kartu pembungkus. Sheet `Info Katering` dan `Hubungi Admin` disatukan dengan Home di `lib/ui/catering_sheets.dart` dengan tampilan flat langsung di atas sheet (tanpa card-in-sheet) dan `useRootNavigator: true`. Navigasi di `lib/router.dart` (`appRouterProvider`) kini mengecek sesi `FirebaseAuth.instance.currentUser` & `authStateChanges` sehingga pengguna yang sudah login langsung masuk ke `/home` saat aplikasi dibuka ulang.
- Bottom Navigation: Tinggi 64 px, diletakkan di tengah dengan lebar maksimum, ikon dan label tetap sejajar serta state aktif maroon.
- Login/Register: Teks tab terpilih putih; dropdown kelas/jurusan menggunakan dekorasi underline transparan yang sama dengan text field. Logo dipusatkan eksplisit.

Catatan desain: Figma MCP berhasil memberikan design context dan screenshot untuk Login, Home, Order, Checkout, dan History; MCP kemudian mencapai batas pemakaian Starter sehingga asset/variable export lanjutan tidak tersedia. Node Profile yang diperiksa hanya berisi bottom navigation, jadi konten Profile masih mengikuti screenshot/spec lokal. Greeting tetap menggunakan data mock dari `greetings.dart`. Perlu verifikasi visual akhir di emulator karena asset foto/vector Figma belum dapat diekspor.

## 2. Daftar file dibuat/diubah per halaman

- Login/Register: `lib/ui/auth_page.dart`, `lib/widgets/logo_widget.dart`, `lib/core/constants.dart` (register tidak diubah dalam pass desain card)
- Home: `lib/ui/home_page.dart`
- Order: `lib/ui/order_page.dart`, `lib/ui/demo_state.dart`
- Checkout: `lib/ui/checkout_page.dart`, `lib/ui/demo_state.dart`
- History: `lib/ui/history_page.dart`, `lib/ui/demo_state.dart`
- Profile: `lib/ui/profile_page.dart`, `lib/ui/edit_profile_page.dart`, `lib/ui/change_username_page.dart`, `lib/ui/change_password_page.dart`, `lib/router.dart`
- Shared/Theme/Layout: `lib/core/theme.dart`, `lib/core/motion.dart`, `lib/ui/shared_widgets.dart`, `lib/ui/catering_sheets.dart`, `lib/ui/main_shell.dart`
- Admin contact flow: `lib/services/admin_whatsapp_service.dart`

## 3. Design token & widget reusable yang dibuat

- `AppColors`, `AppRadius`, `AppShadows`, `AppTextStyles` di `lib/core/theme.dart`
- `AppMotion` (`easeOut`, `fadeTabPage`, `slideDetailPage`, `authPage`, `profileAvatarHeroTag`) dan `AppPressScale` di `lib/core/motion.dart` untuk animasi transisi halaman, Hero avatar `Profile` ↔ `Edit Profile`, serta press/hover micro-interaction yang konsisten di seluruh halaman.
- `AppColors.borderSelected` untuk state selected pada card hari dan metode pembayaran; `AppColors.chipBackground` untuk filter history.
- `DemoPrimaryButton`, `DemoSectionTitle`, `DemoTopBar`, `_AuthInput`, `_DropdownInput`, `_AuthTab` di `lib/ui/shared_widgets.dart`
- `AppConstants` dan `kelasOptions`/`jurusanOptions` di `lib/core/constants.dart`
- `AdminWhatsappService` di `lib/services/admin_whatsapp_service.dart`

## 4. Package/dependency yang ditambahkan

- `url_launcher: ^6.3.0` â€” untuk membuka link WhatsApp admin ke URL external application.
- `google_fonts: ^6.3.3` â€” agar teks mengikuti desain dengan Playfair Display, Plus Jakarta Sans, dan fallback sans serif. Dinaikkan dari `^6.3.0` karena 6.3.0 gagal dikompilasi pada Flutter 3.47/Dart 3.13 (error `const` map dengan key `FontWeight`); 6.3.2 sudah membuat map tersebut non-const dan 6.3.3 menghapus pemakaian `FontWeight.index` yang deprecated.

## 5. Data dummy/mock yang dipakai

- `lib/core/greetings.dart` â€” pilihan greeting acak yang digunakan kembali pada home.
- `lib/core/constants.dart` â€” daftar kelas, jurusan, dan nomor admin placeholder.
- `lib/ui/demo_state.dart` â€” state lokal untuk pesanan, tagihan, status bayar, dan history.
- `lib/ui/home_page.dart` â€” daftar menu mingguan statis untuk preview UI.
- `lib/ui/auth_page.dart` â€” field form demo tanpa submit real.

## 6. Daftar TODO(backend)

- `lib/ui/auth_page.dart`: register butuh `createUser`/`signUp`, simpan nama lengkap, username, kelas, jurusan, nomor telepon, password. Bentuk data yang diharapkan: `{ fullName: String, username: String, kelas: String, jurusan: String, phone: String, password: String }`.
- `lib/ui/home_page.dart`: data menu mingguan, saldo/tagihan, preferensi user, dan informasi akun harus diambil dari backend.
- `lib/ui/order_page.dart`: pilih menu, hari kerja, jumlah, dan checkout action butuh koneksi ke data menu + cart state backend real.
- `lib/ui/checkout_page.dart`: simpan order, hitung total, metode pembayaran, dan status hutang harus dihubungkan ke database/backend.
- `lib/ui/history_page.dart`: riwayat order, status lunas/belum lunas, total seluruh ketring, dan invoice harus datang dari API/database.
- `lib/ui/profile_page.dart`: edit profile, ubah password, dan logout harus terhubung ke auth/user backend.
- `lib/services/admin_whatsapp_service.dart`: message templates siap, tapi nomor admin tetap placeholder dan data user masih dummy hingga backend tersedia.
- `lib/core/constants.dart`: `ADMIN_WA_NUMBER` placeholder dan opsi data default harus digantikan bila backend sudah siap.

## 7. Keputusan yang diambil dan alasannya

- Sapaan home dipilih satu kali secara acak dari `greetings.dart` saat halaman dibuka, sesuai implementasi greetings yang sudah tersedia.
- Dropdown register dibenahi agar tetap minimalis dan konsisten dengan style underline input, tanpa mengubah urutan field atau tampilan utama register yang sudah disepakati.
- Figma dijadikan sumber utama ketika ada perbedaan dengan screenshot. Mengikuti Figma menjaga konsistensi visual dengan brief yang diberikan.
- Semua aksi yang membutuhkan data real dipertahankan dalam bentuk demo UI dan diberi komentar `TODO(backend): ...` agar jelas batas frontend vs backend.

## 8. Hal yang belum dikerjakan / langkah berikutnya

- Memvalidasi secara visual pada emulator/device dan menyempurnakan sisa selisih bila ditemukan.
- Avatar profile masih placeholder ikon karena tidak ada foto profil dummy di asset proyek.
- Foto menu dan asset vector belum dapat diekspor dari Figma karena batas tool MCP; area gambar menu masih menggunakan treatment gradient lokal.
- Validasi setelah pass Figma: `flutter analyze`, `flutter test`, dan `git diff --check` lulus. UI juga diperiksa melalui Chrome pada viewport 440Ã—935; emulator Android tidak tersedia.

## 9. Aturan untuk tool backend

- File UI yang boleh disentuh oleh backend: `lib/ui/*`, `lib/core/*`, `lib/services/admin_whatsapp_service.dart`, `lib/widgets/*`.
- File yang tidak boleh diubah tanpa koordinasi frontend: semua file UI yang sudah dibuat dan semua design token/widget reusable. Backend hanya boleh menambahkan integrasi di area yang sudah dibubuhi `TODO(backend): ...`, bukan mengganti layout/tema.
- Semua perubahan backend harus tetap menjaga frontend-only scope dan tidak mengubah struktur besar aplikasi atau dependency inti tanpa dicatat di log ini.

## 10. Perbaikan build & lingkungan (16 Okt 2026)

Task: memperbaiki agar proyek bisa di-build/dijalankan di laptop ini (di PC user sebelumnya sudah bisa).
Tidak ada perubahan UI, layout, tema, atau logic aplikasi pada task ini.

Penyebab dan perbaikan:

- `android/gradle/wrapper/gradle-wrapper.properties`: Gradle `8.13` â†’ `8.14`. Flutter 3.47 menolak Gradle di bawah 8.14.
- `android/settings.gradle`: Kotlin (`org.jetbrains.kotlin.android`) `1.9.24` â†’ `2.2.20`. Flutter 3.47 memerlukan Kotlin minimal 2.2.20, build gagal dengan pesan "Your project's Kotlin version is lower than Flutter's minimum supported version of 2.2.20".
- `pubspec.yaml` + `pubspec.lock`: `google_fonts` `^6.3.0` â†’ `^6.3.3`. Versi 6.3.0 (yang terkunci di lock file) gagal dikompilasi pada Dart 3.13.

Verifikasi yang sudah dijalankan:

- `flutter pub get` â€” sukses, `google_fonts` terpasang 6.3.3.
- `flutter build apk --debug` â€” **berhasil** (`âˆš Built build\app\outputs\flutter-apk\app-debug.apk`, 412.6s). Ini task `assembleDebug` yang tadinya gagal.
- `flutter build web --debug` â€” **berhasil** (`âˆš Built build\web`, 84.0s). Ini target tempat error `google_fonts` pertama kali muncul.
- `flutter analyze` â€” 0 error; 4 issue lama (1 unused import, 2 `unawaited_return_in_try_block`, 1 deprecation `value`), bukan dari perubahan ini.
- `flutter test` â€” 34 test, semuanya lulus.
- `flutter run -d web-server --web-port 8091 --debug` â€” **berhasil**: app ter-build dan tersaji di `http://localhost:8091` (perintah `flutter run` yang tadinya gagal). Proses dihentikan lagi setelah verifikasi.
- `git diff --check` â€” bersih.

Belum diverifikasi: menjalankan app di perangkat/emulator Android. `flutter devices` di laptop ini hanya mendeteksi Windows desktop, Chrome, dan Edge (tidak ada device/emulator Android), jadi `assembleDebug` yang tadinya gagal sudah dipastikan lolos, tetapi instalasi ke perangkat Android belum dicoba.

Peringatan yang masih ada (belum dikerjakan, hanya warning, tidak memblokir build):

- Flutter memperingatkan Gradle 8.14 dan AGP 8.11.1 dan Kotlin 2.2.20 akan segera di-drop; disarankan Gradle â‰¥ 9.1.0, AGP â‰¥ 9.0.1, Kotlin â‰¥ 2.3.20. Belum dinaikkan karena AGP 9 mengubah DSL (`android.newDsl`) dan berisiko merusak konfigurasi yang ada.
- `android/app/build.gradle` masih `sourceCompatibility`/`targetCompatibility` Java 8 (muncul warning "source value 8 is obsolete").
- Toolchain laptop: Flutter 3.47.7, Dart 3.13.5.

## 11. Migrasi state management Riverpod: ChangeNotifier ke Notifier (19 Okt 2026)

Task: mengubah `demo_state.dart` dari pola `ChangeNotifier` + `ChangeNotifierProvider` ke pola `Notifier` + `NotifierProvider` (Riverpod 3.x) dengan state immutable, karena UI tidak rebuild saat state mutation.

Penyebab bug: Riverpod 3 membandingkan state lama vs baru dengan `!=` (`defaultUpdateShouldNotify`). Pola lama memakai `notifyListeners()` pada instance yang sama sehingga tidak memicu rebuild, dan `ChangeNotifierProvider` di flutter_riverpod 3.4.3 hanya tersedia via jalur `legacy.dart`.

Perubahan file:

- `lib/ui/demo_state.dart`: `DemoOrderState` kini immutable (field `final`, constructor + `copyWith` dengan flag `clearDebt`/`clearDebtTarget`). `DemoOrderNotifier extends Notifier<DemoOrderState>`; semua mutator (`toggleDay`, `selectPayment`, `prepareDebtPayment`, `addDemoOrder`) membangun instance baru via `state = state.copyWith(...)`. Logika `addDemoOrder` (termasuk cabang bayar hutang) dipindahkan penuh ke notifier.
- `lib/ui/checkout_page.dart`: `order.addDemoOrder()` diganti `ref.read(demoOrderProvider.notifier).addDemoOrder()`.
- `test/widget_test.dart`: test state diganti pakai `ProviderContainer` + `container.read(demoOrderProvider.notifier)`.
- `order_page.dart`, `home_page.dart`, `history_page.dart`: tidak perlu diubah, sudah memakai `ref.watch(demoOrderProvider)` / `ref.read(demoOrderProvider.notifier)`.

Verifikasi: `flutter analyze` pada keenam file yang disentuh — 0 issue. `flutter test` — 34 test lulus (termasuk ekspektasi total 40000/60000, order baru `isPaid: false`, dan simulasi bayar hutang 'Oktober, Minggu 2' menjadi lunas).

Belum diverifikasi: rebuild UI di runtime (emulator/device) karena tidak ada Android device di lingkungan ini; hanya terbukti lewat test provider.


## 12. Polish Filter Tabs History Page (27 Okt 2026)

Task: Menyelaraskan filter tab bar di halaman History (_HistoryFilters) dengan desain referensi docs/history.png.
Judul halaman tetap dipertahankan 'History' sesuai preferensi user.

Perubahan:
- lib/ui/history_page.dart: Mengganti ChoiceChip (Material capsule + elevation shadow) dengan custom segmented tab bar berbasis Row + Expanded (flex 7, 10, 8) dan InkWell + AnimatedContainer.
  * Corner radius: BorderRadius.circular(12) (rounded rectangle, bukan stadium/capsule 999).
  * Dimensi: Tinggi fixed 38 dp, membentang penuh di antara padding horizontal 28 dp dengan gap 12 dp antar tab.
  * Warna: Tab aktif (Semua) solid Maroon (AppColors.primary) dengan teks putih FontWeight.w600; tab inaktif (Sudah Lunas, Belum Lunas) background peach lembut (AppColors.chipBackground) dengan teks gelap (AppColors.inkVariant).
  * Elevation: 0 (flat tanpa drop shadow, sesuai PNG).
- docs/design-specs/history.md: Diperbarui untuk mencatat spesifikasi filter tabs dan preferensi judul 'History'.

Verifikasi:
- flutter analyze — 0 error, 0 warning (bersih).
- flutter test — 34 test seluruhnya lulus.

## 13. Implementasi Pull-to-Refresh di Home Page (27 Okt 2026)

Task: Menambahkan interaksi pull-to-refresh (seperti GoPay) pada halaman Home (HomePage).

Perubahan:
- lib/ui/home_page.dart:
  * Membungkus ListView utama dengan RefreshIndicator (color: AppColors.primary, ackgroundColor: Colors.white).
  * Menambahkan physics: const AlwaysScrollableScrollPhysics() agar gesture tarik ke bawah selalu aktif di layar berbagai ukuran.
  * Menambahkan fungsi _onRefresh() yang mensimulasikan reload data (700ms), mengacak kembali greeting sapaan (_greeting = getRandomGreeting()), dan membubuhkan komentar TODO(backend) untuk fetch ulang menu, saldo tagihan, dan data profil saat backend aktif.

Verifikasi:
- flutter analyze — 0 error, 0 warning (bersih).
- flutter test — 34 test seluruhnya lulus.

## 14. Eksperimen Penghapusan Kotak Ikon Header di History Page (27 Okt 2026)

Task: Menghapus kotak ikon receipt di bagian atas halaman History (HistoryPage) untuk membandingkan tampilan dengan halaman lain.

Perubahan:
- lib/ui/history_page.dart:
  * Menghapus widget Center(Container(... Icons.receipt_long_outlined ...)) dan SizedBox(height: 10) di atas judul.
  * Menyesuaikan padding atas ListView dari 18 dp menjadi 12 dp dan font size judul menjadi 24 dp.
- 	est/widget_test.dart:
  * Mengubah ekspektasi widget test dari ind.byIcon(Icons.receipt_long_outlined) menjadi ind.text('History').
- docs/design-specs/history.md:
  * Mencatat penghapusan kotak ikon receipt pada spec layout.

Verifikasi:
- flutter analyze — 0 error, 0 warning (bersih).
- flutter test — 34 test seluruhnya lulus.

## 15. Penyelarasan Header History Page Sesuai Desain PNG Baru (29 Okt 2026)

Task: Menyelaraskan header History (`lib/ui/history_page.dart`) dengan desain referensi terbaru `docs/history.png`.

Perubahan:
- `lib/ui/history_page.dart`:
  * Mengubah judul 'History' menjadi rata kiri (*left-aligned*), menggunakan font `AppTextStyles.welcome` (Playfair Display) 28 dp dengan warna maroon `AppColors.primaryDark`.
  * Mengganti subjudul "Total Seluruh Ketring" dan nominal total dengan teks subjudul rata kiri 'hhhhhhhhhhhhhhistory' (`AppTextStyles.bodySmall`, `AppColors.textSecondary`).
  * Menyesuaikan padding atas ListView menjadi `EdgeInsets.fromLTRB(28, 8, 28, 24)` dan jarak vertikal antar elemen (`SizedBox(height: 4)` dan `14 dp`).
- `test/widget_test.dart`:
  * Menyesuaikan pencarian teks dari 'Total Seluruh Ketring:' menjadi 'hhhhhhhhhhhhhhistory'.
- `docs/design-specs/history.md`:
  * Diperbarui mencatat spesifikasi header rata kiri baru.

Verifikasi:
- `flutter analyze` — 0 error, 0 warning (bersih).
- `flutter test` — 34 test seluruhnya lulus.


## 29. Koreksi Presisi Corner Radius Filter Tab History ke Rounded Rectangle 10 dp (02 Nov 2026)

Task: Mengoreksi corner radius filter tabs `_HistoryFilters` ("Semua", "Sudah Lunas", "Belum Lunas") dari 20 dp (kapsul/oval) menjadi rounded rectangle 10 dp persis sesuai analisis piksel pada gambar acuan desain `docs/history.png`.

Akar Masalah:
- Sebelumnya pada commit `9eb032a` dan `7e048f1`, corner radius filter tabs diset ke `BorderRadius.circular(20)`. Dengan tinggi tombol 38 dp, radius 20 dp menghasilkan bentuk kapsul/stadium oval penuh.
- Berdasarkan verifikasi piksel langsung pada `docs/history.png` (tinggi tombol 36 px pada canvas 437 px), kurva sudut tombol dimulai 10 piksel dari sisi atas dan kiri, yang membuktikan radius aslinya adalah rounded rectangle 10 dp (bukan kapsul bulat).

Perubahan:
- `lib/ui/history_page.dart`:
  * Mengembalikan `borderRadius` pada `InkWell` dan `BoxDecoration` `_HistoryFilters` menjadi `BorderRadius.circular(10)`.
- `docs/design-specs/history.md`:
  * Memperbarui spesifikasi tab filter menjadi `radius 10`.

Verifikasi:
- `flutter analyze` — 0 error, 0 warning (bersih).
- `flutter test` — 34 test seluruhnya lulus.

## 16. Penyelarasan Tipografi, Header Brand DIAN CATERING, dan Konsistensi Tombol (29 Okt 2026)

Task: Menyelaraskan font Weekly Menu, memperbaiki ukuran tombol preferensi di Home, menyeragamkan bahasa tombol CTA di History, dan memasang top bar brand DIAN CATERING dengan tombol bantuan [?].

Perubahan:
- `lib/core/theme.dart`:
  * Mengubah `AppText.sectionTitle` ('Weekly Menu') dari Playfair Display menjadi `GoogleFonts.plusJakartaSans` w600 (SemiBold) 18 dp.
- `lib/ui/shared_widgets.dart`:
  * Memperbarui `DemoTopBar` dengan mode `showBrand`: menampilkan logo bulat `assets/logo.png` (24 dp) + teks `DIAN CATERING` (`Playfair Display` 14 dp w700 letterSpacing 1.2 maroon) di kiri, serta tombol rounded `[ ? ]` di kanan.
- `lib/ui/home_page.dart`:
  * Menggunakan `DemoTopBar(showBrand: true, onHelpTap: () => _showHelpSheet(context))`.
  * Menambahkan `_showHelpSheet` berisi modal panduan katering: batas waktu order (maks 21:30 WIB), syarat pay later / ngutang (plafon maks Rp 100.000), dan tombol hubungi WhatsApp admin.
  * Mengubah `_OutlinedPill` ('Atur Preferensi') menjadi ringkas/compact (lebar 156 dp, tinggi 38 dp, radius 12 dp) dengan `GoogleFonts.plusJakartaSans` w600, sesuai desain referensi.
  * Memperbarui `_PrimaryButton` ('Start Buying!') agar menggunakan `GoogleFonts.plusJakartaSans` w600.
- `lib/ui/history_page.dart`:
  * Menyeragamkan label tombol pelunasan dari 'Bayar Sekarang' menjadi 'Pay Now' agar konsisten dengan Home & Order.
- `test/widget_test.dart`:
  * Menyesuaikan ekspektasi test tombol menjadi 'Pay Now'.

Verifikasi:
- `flutter analyze` — 0 error, 0 warning (bersih).
- `flutter test` — 34 test seluruhnya lulus.


## 29. Koreksi Presisi Corner Radius Filter Tab History ke Rounded Rectangle 10 dp (02 Nov 2026)

Task: Mengoreksi corner radius filter tabs `_HistoryFilters` ("Semua", "Sudah Lunas", "Belum Lunas") dari 20 dp (kapsul/oval) menjadi rounded rectangle 10 dp persis sesuai analisis piksel pada gambar acuan desain `docs/history.png`.

Akar Masalah:
- Sebelumnya pada commit `9eb032a` dan `7e048f1`, corner radius filter tabs diset ke `BorderRadius.circular(20)`. Dengan tinggi tombol 38 dp, radius 20 dp menghasilkan bentuk kapsul/stadium oval penuh.
- Berdasarkan verifikasi piksel langsung pada `docs/history.png` (tinggi tombol 36 px pada canvas 437 px), kurva sudut tombol dimulai 10 piksel dari sisi atas dan kiri, yang membuktikan radius aslinya adalah rounded rectangle 10 dp (bukan kapsul bulat).

Perubahan:
- `lib/ui/history_page.dart`:
  * Mengembalikan `borderRadius` pada `InkWell` dan `BoxDecoration` `_HistoryFilters` menjadi `BorderRadius.circular(10)`.
- `docs/design-specs/history.md`:
  * Memperbarui spesifikasi tab filter menjadi `radius 10`.

Verifikasi:
- `flutter analyze` — 0 error, 0 warning (bersih).
- `flutter test` — 34 test seluruhnya lulus.


## 17. Pengembalian Font 'Punya request khusus?' dan Penyesuaian Ukuran Tombol History (29 Okt 2026)

Task: Mengembalikan font judul 'Punya request khusus?' ke desain orisinal (Playfair Display bold serif) dan mengecilkan ukuran tombol 'Pay Now' di kartu riwayat History agar proporsional dan tidak mendominasi kartu.

Perubahan:
- `lib/ui/home_page.dart`:
  * Mengembalikan font judul 'Punya request khusus?' pada `_RequestCard` secara eksplisit menggunakan `GoogleFonts.playfairDisplay` (ukuran 22 dp, w700 bold, warna `0xFF261900`), terlepas dari `AppText.sectionTitle`.
- `lib/ui/shared_widgets.dart`:
  * Menjadikan `DemoPrimaryButton` fleksibel dengan parameter opsional `height` (default 52 dp), `fontSize` (default 16 dp), `borderRadius` (default 14 dp), serta bayangan tombol yang menyesuaikan ukuran (`AppShadows.buttonSoft` untuk tombol kecil < 45 dp).
- `lib/ui/history_page.dart`:
  * Menyesuaikan tombol 'Pay Now' di dalam kartu `_HistoryCard` menjadi lebih ramping dan proporsional (`height: 38`, `fontSize: 13.5`, `borderRadius: 10`), selaras dengan baris rincian kartu katering (~36 dp).
- `test/widget_test.dart`:
  * Menyesuaikan matcher `Icons.check_circle_outline` menjadi `findsWidgets` karena berkurangnya tinggi kartu membuat kartu lunas kedua ikut tampak dalam viewport uji.

Verifikasi:
- `flutter analyze` — 0 error, 0 warning (bersih).
- `flutter test` — 34 test seluruhnya lulus.


## 29. Koreksi Presisi Corner Radius Filter Tab History ke Rounded Rectangle 10 dp (02 Nov 2026)

Task: Mengoreksi corner radius filter tabs `_HistoryFilters` ("Semua", "Sudah Lunas", "Belum Lunas") dari 20 dp (kapsul/oval) menjadi rounded rectangle 10 dp persis sesuai analisis piksel pada gambar acuan desain `docs/history.png`.

Akar Masalah:
- Sebelumnya pada commit `9eb032a` dan `7e048f1`, corner radius filter tabs diset ke `BorderRadius.circular(20)`. Dengan tinggi tombol 38 dp, radius 20 dp menghasilkan bentuk kapsul/stadium oval penuh.
- Berdasarkan verifikasi piksel langsung pada `docs/history.png` (tinggi tombol 36 px pada canvas 437 px), kurva sudut tombol dimulai 10 piksel dari sisi atas dan kiri, yang membuktikan radius aslinya adalah rounded rectangle 10 dp (bukan kapsul bulat).

Perubahan:
- `lib/ui/history_page.dart`:
  * Mengembalikan `borderRadius` pada `InkWell` dan `BoxDecoration` `_HistoryFilters` menjadi `BorderRadius.circular(10)`.
- `docs/design-specs/history.md`:
  * Memperbarui spesifikasi tab filter menjadi `radius 10`.

Verifikasi:
- `flutter analyze` — 0 error, 0 warning (bersih).
- `flutter test` — 34 test seluruhnya lulus.


## 18. Penyesuaian Bobot Font Item Weekly Menu Menjadi SemiBold (29 Okt 2026)

Task: Mengubah bobot teks judul menu mingguan (`item.title` seperti *Ayam Teriyaki*, *Nasi Goreng Spesial*) dari `FontWeight.w700` (Bold) menjadi `FontWeight.w600` (SemiBold), serta migrasi `TextStyle(fontFamily: 'Plus Jakarta Sans')` mentah ke `GoogleFonts.plusJakartaSans` agar tidak fallback ke system font (Roboto).

Perubahan:
- `lib/ui/home_page.dart`:
  * Mengubah judul menu di `_MenuCard` dari `FontWeight.w700` (Bold) &rarr; `FontWeight.w600` (SemiBold) menggunakan `GoogleFonts.plusJakartaSans`.
  * Memperbarui `_MenuCard` subtitle, `_DayChip`, `_CardActionButton`, dan `_RequestCard` deskripsi agar menggunakan `GoogleFonts.plusJakartaSans` secara konsisten.

Verifikasi:
- `dart analyze lib/ui/home_page.dart` — 0 issues found.
- `flutter test` — 34 test seluruhnya lulus.


## 19. Perbaikan Simetri Logo dan Normalisasi Bayangan Halaman Login/Register (29 Okt 2026)

Task: Memperbaiki artefak bayangan mencuat di kiri atas logo dan memusatkan gambar logo yang sebelumnya tidak simetris (off-center).

Perubahan:
- `assets/logo.png`:
  * Memotong (*crop*) margin kosong transparan 34 piksel di sisi kiri sehingga logo lingkaran maroon berada tepat di tengah (*centered*) dalam kanvas bujur sangkar simetris 408 × 408 piksel.
- `lib/widgets/logo_widget.dart`:
  * Mengubah konfigurasi `BoxShadow` pada `AppLogo` dan `AppLogoFallback` dari `Offset(-4, 4)` dengan `blurRadius: 4` (yang melempar sabit abu-abu ke kiri atas) menjadi `Offset(0, 6)` dengan `blurRadius: 16` dan `Color(0x26000000)` (bayangan alami dan lembut yang jatuh ke bawah).

Verifikasi:
- `dart analyze .` — 0 issues found.
- `flutter test` — 34 test seluruhnya lulus.


## 20. Perbaikan Posisi Vertikal dan Pencegahan Teks Terpotong pada Tab Auth (29 Okt 2026)

Task: Memperbaiki alignment tab pill Login/Register yang sebelumnya condong ke bawah dan menyebabkan ekor huruf bawah (seperti huruf 'g') terpotong (*clipped*).

Perubahan:
- `lib/ui/auth_page.dart`:
  * Mengganti `FilledButton` pada `_AuthTab` dengan `Material` + `InkWell` + `AnimatedContainer` berukuran tinggi 40 dp dengan `alignment: Alignment.center`.
  * Menghapus padding tersembunyi bawaan Material 3 dan elevasi yang sebelumnya menekan teks ke bawah.
  * Menetapkan `height: 1.2` pada teks Plus Jakarta Sans SemiBold agar ekor huruf 'g' pada kata "Login" dan "Register" utuh dan tidak terpotong.

Verifikasi:
- `dart analyze lib/ui/auth_page.dart` — 0 issues found.
- `flutter test` — 34 test seluruhnya lulus.


## 21. Penyesuaian Header Home: Penghapusan Logo dan Penempatan Judul Rata Tengah (29 Okt 2026)

Task: Menghapus logo lingkaran di samping tulisan brand pada header beranda Home Page dan memusatkan teks brand 'DIAN CATERING' secara rata tengah (*center*), dengan tombol bantuan [?] tetap berada di sisi kanan.

Perubahan:
- `lib/ui/shared_widgets.dart`:
  * Menghapus widget kontainer `assets/logo.png` (24 dp) dari `DemoTopBar` mode `showBrand`.
  * Menyelaraskan teks judul `DIAN CATERING` (`Playfair Display` 14.5 dp w700 letterSpacing 1.4 maroon) menjadi tepat di tengah (*centered*) menggunakan `Expanded` dan penyeimbang `SizedBox(width: 30)` di sisi kiri untuk mengimbangi tombol bantuan `[ ? ]` (30 dp) di sisi kanan.

Verifikasi:
- `dart analyze lib/ui/shared_widgets.dart` — 0 issues found.
- `flutter test` — 34 test seluruhnya lulus.


## 22. Penanganan Overflow pada Modal Bottom Sheet Help dan Admin (29 Okt 2026)

Task: Memperbaiki kendala render overflow (`BOTTOM OVERFLOWED BY 8.7 PIXELS`) pada bottom sheet bantuan (Help Sheet) dan mengamankan Admin Sheet agar konten dapat beradaptasi secara fleksibel di semua resolusi layar HP.

Perubahan:
- `lib/ui/home_page.dart`:
  * Menambahkan parameter `isScrollControlled: true` pada `showModalBottomSheet` di `_showHelpSheet` dan `_showAdminSheet` sehingga modal tidak dibatasi secara statis pada 56% tinggi layar.
  * Membungkus isi konten modal dengan `SingleChildScrollView` sehingga seluruh kartu panduan dan tombol aksi tetap tampil lega, utuh, dan dapat di-*scroll* dengan mulus pada perangkat berlayar lebih kecil.

Verifikasi:
- `dart analyze lib/ui/home_page.dart` — 0 issues found.
- `flutter test` — 34 test seluruhnya lulus.


## 23. Penyesuaian Penamaan Hint Field Form Register (02 Nov 2026)

Task: Mengubah label teks petunjuk (hint) pada input form Register agar konsisten menggunakan format penamaan baru sesuai arahan: Fullname, Username, Class, Major, No Telp, Password.

Perubahan:
- `lib/ui/auth_page.dart`:
  * Mengubah hint 'Nama lengkap' menjadi 'Fullname'.
  * Mengubah hint dropdown 'Kelas' menjadi 'Class'.
  * Mengubah hint dropdown 'Jurusan' menjadi 'Major'.
  * Mengubah hint 'Nomor telepon' menjadi 'No Telp'.
- `docs/design-specs/login.md`:
  * Diperbarui mencatat spesifikasi hint baru pada form Register.

Verifikasi:
- `flutter analyze` — 0 error, 0 warning (bersih).
- `flutter test` — 34 test seluruhnya lulus.


## 29. Koreksi Presisi Corner Radius Filter Tab History ke Rounded Rectangle 10 dp (02 Nov 2026)

Task: Mengoreksi corner radius filter tabs `_HistoryFilters` ("Semua", "Sudah Lunas", "Belum Lunas") dari 20 dp (kapsul/oval) menjadi rounded rectangle 10 dp persis sesuai analisis piksel pada gambar acuan desain `docs/history.png`.

Akar Masalah:
- Sebelumnya pada commit `9eb032a` dan `7e048f1`, corner radius filter tabs diset ke `BorderRadius.circular(20)`. Dengan tinggi tombol 38 dp, radius 20 dp menghasilkan bentuk kapsul/stadium oval penuh.
- Berdasarkan verifikasi piksel langsung pada `docs/history.png` (tinggi tombol 36 px pada canvas 437 px), kurva sudut tombol dimulai 10 piksel dari sisi atas dan kiri, yang membuktikan radius aslinya adalah rounded rectangle 10 dp (bukan kapsul bulat).

Perubahan:
- `lib/ui/history_page.dart`:
  * Mengembalikan `borderRadius` pada `InkWell` dan `BoxDecoration` `_HistoryFilters` menjadi `BorderRadius.circular(10)`.
- `docs/design-specs/history.md`:
  * Memperbarui spesifikasi tab filter menjadi `radius 10`.

Verifikasi:
- `flutter analyze` — 0 error, 0 warning (bersih).
- `flutter test` — 34 test seluruhnya lulus.


## 24. Penyelarasan Visual: Shadow Tab, Gradasi Checkout, Border Order, & Ikon Status History (02 Nov 2026)

Task: Menyelaraskan 4 elemen visual dengan referensi desain PNG di `docs/`: menambahkan bayangan halus pada tab aktif Login/Register, meluruskan arah gradasi header Checkout secara vertikal, mempertegas border kartu terpilih di Order, dan mengganti ikon status belum lunas di History menjadi ikon jam. Bayangan kartu riwayat History dipertahankan sesuai instruksi.

Perubahan:
- `lib/ui/auth_page.dart`:
  * Menambahkan `boxShadow` maroon halus (`Color(0x339E003A)`, `blurRadius: 8`, `offset: Offset(0, 3)`) pada tab `_AuthTab` saat terseleksi (*selected*).
- `lib/ui/checkout_page.dart`:
  * Mengubah arah `LinearGradient` pada banner total pembayaran atas dari `Alignment.topLeft -> bottomRight` menjadi vertikal murni `Alignment.topCenter -> Alignment.bottomCenter`.
- `lib/ui/order_page.dart`:
  * Mempertegas `Border.all` pada kartu hari `_DayCard` dan kartu metode pembayaran `_PaymentChoice` saat terpilih (*selected*) menggunakan `AppColors.primary` (maroon pekat) dengan ketebalan 1.5 dp.
- `lib/ui/history_page.dart`:
  * Mengganti ikon status riwayat belum lunas dari `Icons.error_outline` menjadi `Icons.access_time` (ikon jam/waktu) sesuai desain `docs/history.png`.
- `test/widget_test.dart`:
  * Menyesuaikan matcher pencarian ikon status riwayat belum lunas menjadi `Icons.access_time`.

Verifikasi:
- `flutter analyze` — 0 error, 0 warning (bersih).
- `flutter test` — 34 test seluruhnya lulus.


## 29. Koreksi Presisi Corner Radius Filter Tab History ke Rounded Rectangle 10 dp (02 Nov 2026)

Task: Mengoreksi corner radius filter tabs _HistoryFilters ('Semua', 'Sudah Lunas', 'Belum Lunas') dari 20 dp (kapsul/oval) menjadi rounded rectangle 10 dp persis sesuai analisis piksel pada gambar acuan desain docs/history.png.

Akar Masalah:
- Sebelumnya pada commit 9eb032a dan 7e048f1, corner radius filter tabs diset ke BorderRadius.circular(20). Dengan tinggi tombol 38 dp, radius 20 dp menghasilkan bentuk kapsul/stadium oval penuh.
- Berdasarkan verifikasi piksel langsung pada docs/history.png (tinggi tombol 36 px pada canvas 437 px), kurva sudut tombol dimulai 10 piksel dari sisi atas dan kiri, yang membuktikan radius aslinya adalah rounded rectangle 10 dp (bukan kapsul bulat).

Perubahan:
- lib/ui/history_page.dart:
  * Mengembalikan borderRadius pada InkWell dan BoxDecoration _HistoryFilters menjadi BorderRadius.circular(10).
- docs/design-specs/history.md:
  * Memperbarui spesifikasi tab filter menjadi radius 10.

Verifikasi:
- flutter analyze — 0 error, 0 warning (bersih).
- flutter test — 34 test seluruhnya lulus.


## 29. Koreksi Presisi Corner Radius Filter Tab History ke Rounded Rectangle 10 dp (02 Nov 2026)

Task: Mengoreksi corner radius filter tabs `_HistoryFilters` ("Semua", "Sudah Lunas", "Belum Lunas") dari 20 dp (kapsul/oval) menjadi rounded rectangle 10 dp persis sesuai analisis piksel pada gambar acuan desain `docs/history.png`.

Akar Masalah:
- Sebelumnya pada commit `9eb032a` dan `7e048f1`, corner radius filter tabs diset ke `BorderRadius.circular(20)`. Dengan tinggi tombol 38 dp, radius 20 dp menghasilkan bentuk kapsul/stadium oval penuh.
- Berdasarkan verifikasi piksel langsung pada `docs/history.png` (tinggi tombol 36 px pada canvas 437 px), kurva sudut tombol dimulai 10 piksel dari sisi atas dan kiri, yang membuktikan radius aslinya adalah rounded rectangle 10 dp (bukan kapsul bulat).

Perubahan:
- `lib/ui/history_page.dart`:
  * Mengembalikan `borderRadius` pada `InkWell` dan `BoxDecoration` `_HistoryFilters` menjadi `BorderRadius.circular(10)`.
- `docs/design-specs/history.md`:
  * Memperbarui spesifikasi tab filter menjadi `radius 10`.

Verifikasi:
- `flutter analyze` — 0 error, 0 warning (bersih).
- `flutter test` — 34 test seluruhnya lulus.


## 25. Penghapusan Header Profile pada Halaman Order dan History (02 Nov 2026)

Task: Menghapus header bar profil (ikon avatar kanan atas `DemoTopBar`) pada halaman Order dan History agar tampilan kedua halaman tersebut menjadi lebih bersih, lega, dan judul langsung menyambut pengguna.

Perubahan:
- `lib/ui/order_page.dart`:
  * Menghapus widget `const DemoTopBar()` dan pembungkus `Column` + `Expanded`.
  * Menjadikan `ListView` langsung sebagai child dari `SafeArea` dengan padding atas yang rapi (`24 dp`).
- `lib/ui/history_page.dart`:
  * Menghapus widget `const DemoTopBar()` dan pembungkus `Column` + `Expanded`.
  * Menjadikan `ListView` langsung sebagai child dari `SafeArea` dengan padding atas proporsional (`20 dp`).
- `docs/design-specs/order.md` & `docs/design-specs/history.md`:
  * Diperbarui mencatat peniadaan top bar / header profile.

Verifikasi:
- `flutter analyze` — 0 error, 0 warning (bersih).
- `flutter test` — 34 test seluruhnya lulus.


## 29. Koreksi Presisi Corner Radius Filter Tab History ke Rounded Rectangle 10 dp (02 Nov 2026)

Task: Mengoreksi corner radius filter tabs `_HistoryFilters` ("Semua", "Sudah Lunas", "Belum Lunas") dari 20 dp (kapsul/oval) menjadi rounded rectangle 10 dp persis sesuai analisis piksel pada gambar acuan desain `docs/history.png`.

Akar Masalah:
- Sebelumnya pada commit `9eb032a` dan `7e048f1`, corner radius filter tabs diset ke `BorderRadius.circular(20)`. Dengan tinggi tombol 38 dp, radius 20 dp menghasilkan bentuk kapsul/stadium oval penuh.
- Berdasarkan verifikasi piksel langsung pada `docs/history.png` (tinggi tombol 36 px pada canvas 437 px), kurva sudut tombol dimulai 10 piksel dari sisi atas dan kiri, yang membuktikan radius aslinya adalah rounded rectangle 10 dp (bukan kapsul bulat).

Perubahan:
- `lib/ui/history_page.dart`:
  * Mengembalikan `borderRadius` pada `InkWell` dan `BoxDecoration` `_HistoryFilters` menjadi `BorderRadius.circular(10)`.
- `docs/design-specs/history.md`:
  * Memperbarui spesifikasi tab filter menjadi `radius 10`.

Verifikasi:
- `flutter analyze` — 0 error, 0 warning (bersih).
- `flutter test` — 34 test seluruhnya lulus.


## 26. Penyelarasan Spacer Header Kosong pada Halaman Order dan History (02 Nov 2026)

Task: Menerapkan header spacer kosong transparan setinggi 48 dp pada halaman Order dan History tanpa ikon avatar profile, agar posisi teks judul ('Your Order', 'History') tetap sejajar vertikal dan konsisten dengan header 'WELCOME' di Home sesuai mockup referensi pengguna.

Perubahan:
- `lib/ui/shared_widgets.dart`:
  * Mengubah `DemoTopBar`: jika `!showBrand && !showBack`, merender `const SizedBox(height: 48)` (header kosong transparan tanpa ikon profil).
  * Menghapus import tak terpakai `go_router`.
- `lib/ui/order_page.dart`:
  * Menempatkan `const DemoTopBar()` dan `const SizedBox(height: 8)` di awal `ListView` dengan `padding: EdgeInsets.fromLTRB(48, 8, 48, 24)`.
- `lib/ui/history_page.dart`:
  * Menempatkan `const DemoTopBar()` dan `const SizedBox(height: 8)` di awal `ListView` dengan `padding: EdgeInsets.fromLTRB(28, 8, 28, 24)`.
- `docs/design-specs/order.md` & `docs/design-specs/history.md`:
  * Diperbarui mencatat header spacer kosong 48 dp.

Verifikasi:
- `flutter analyze` — 0 error, 0 warning (bersih).
- `flutter test` — 34 test seluruhnya lulus.


## 29. Koreksi Presisi Corner Radius Filter Tab History ke Rounded Rectangle 10 dp (02 Nov 2026)

Task: Mengoreksi corner radius filter tabs `_HistoryFilters` ("Semua", "Sudah Lunas", "Belum Lunas") dari 20 dp (kapsul/oval) menjadi rounded rectangle 10 dp persis sesuai analisis piksel pada gambar acuan desain `docs/history.png`.

Akar Masalah:
- Sebelumnya pada commit `9eb032a` dan `7e048f1`, corner radius filter tabs diset ke `BorderRadius.circular(20)`. Dengan tinggi tombol 38 dp, radius 20 dp menghasilkan bentuk kapsul/stadium oval penuh.
- Berdasarkan verifikasi piksel langsung pada `docs/history.png` (tinggi tombol 36 px pada canvas 437 px), kurva sudut tombol dimulai 10 piksel dari sisi atas dan kiri, yang membuktikan radius aslinya adalah rounded rectangle 10 dp (bukan kapsul bulat).

Perubahan:
- `lib/ui/history_page.dart`:
  * Mengembalikan `borderRadius` pada `InkWell` dan `BoxDecoration` `_HistoryFilters` menjadi `BorderRadius.circular(10)`.
- `docs/design-specs/history.md`:
  * Memperbarui spesifikasi tab filter menjadi `radius 10`.

Verifikasi:
- `flutter analyze` — 0 error, 0 warning (bersih).
- `flutter test` — 34 test seluruhnya lulus.


## 27. Penyeragaman Padding Horizontal 20 dp, Token Header 0xFF9E003A, dan Polish History (02 Nov 2026)

Task: Menyeragamkan horizontal padding (margin samping) menjadi 20 dp konsisten di Home, Order, dan History; memusatkan token warna header `AppTextStyles.welcome` ke `0xFF9E003A` di `theme.dart`; menerapkan font weight SemiBold (w600) pada label navigation bar; mengubah filter tabs History menjadi kapsul oval penuh; serta menyelaraskan corner radius tombol pelunasan di History menjadi 8 dp sesuai spesifikasi Figma.

Perubahan:
- `lib/core/theme.dart`:
  * Mengubah warna default `AppTextStyles.welcome` dari `AppColors.primaryDark` (`#7C1036`) menjadi `AppColors.primary` (`#9E003A`).
  * Mengubah font weight `navLabel` dan `navLabelSelected` dari `FontWeight.w500` menjadi `FontWeight.w600` (SemiBold).
- `lib/ui/main_shell.dart`:
  * Menyelaraskan teks label nav item menggunakan `FontWeight.w600` (SemiBold).
- `lib/ui/order_page.dart`:
  * Menyeragamkan horizontal padding `ListView` dari `48 dp` menjadi `20 dp`.
  * Memanggil `AppTextStyles.welcome` langsung tanpa override warna manual.
- `lib/ui/history_page.dart`:
  * Menyeragamkan horizontal padding `ListView` dari `28 dp` menjadi `20 dp`.
  * Memanggil `AppTextStyles.welcome` langsung tanpa override warna manual.
  * Mengubah `borderRadius` filter tab dari `12` menjadi `20` (kapsul rounded penuh sesuai PNG).
  * Menyesuaikan `_HistoryCard`: `borderRadius: 16`, `padding: 14`, `margin: bottom 14`.
  * Menyesuaikan tombol `DemoPrimaryButton`: label `'Bayar Sekarang'` dengan `borderRadius: 8` persis sesuai Figma.
- `test/widget_test.dart`:
  * Menyesuaikan pencarian teks tombol pelunasan dari 'Pay Now' menjadi 'Bayar Sekarang'.

Verifikasi:
- `flutter analyze` — 0 error, 0 warning (bersih).
- `flutter test` — 34 test seluruhnya lulus.


## 29. Koreksi Presisi Corner Radius Filter Tab History ke Rounded Rectangle 10 dp (02 Nov 2026)

Task: Mengoreksi corner radius filter tabs `_HistoryFilters` ("Semua", "Sudah Lunas", "Belum Lunas") dari 20 dp (kapsul/oval) menjadi rounded rectangle 10 dp persis sesuai analisis piksel pada gambar acuan desain `docs/history.png`.

Akar Masalah:
- Sebelumnya pada commit `9eb032a` dan `7e048f1`, corner radius filter tabs diset ke `BorderRadius.circular(20)`. Dengan tinggi tombol 38 dp, radius 20 dp menghasilkan bentuk kapsul/stadium oval penuh.
- Berdasarkan verifikasi piksel langsung pada `docs/history.png` (tinggi tombol 36 px pada canvas 437 px), kurva sudut tombol dimulai 10 piksel dari sisi atas dan kiri, yang membuktikan radius aslinya adalah rounded rectangle 10 dp (bukan kapsul bulat).

Perubahan:
- `lib/ui/history_page.dart`:
  * Mengembalikan `borderRadius` pada `InkWell` dan `BoxDecoration` `_HistoryFilters` menjadi `BorderRadius.circular(10)`.
- `docs/design-specs/history.md`:
  * Memperbarui spesifikasi tab filter menjadi `radius 10`.

Verifikasi:
- `flutter analyze` — 0 error, 0 warning (bersih).
- `flutter test` — 34 test seluruhnya lulus.


## 28. Polish Detail History: Tipografi SemiBold, Spasi Kompak Kartu Transaksi, dan Tombol Pay Now (02 Nov 2026)

Task: Menyelaraskan teks tanggal/waktu kartu transaksi dan teks filter tabs ke font weight SemiBold (w600) via GoogleFonts; merapatkan jarak vertikal antar kartu rincian transaksi (6 dp) dan jarak ke tombol (8 dp) sesuai screenshot Figma; serta mengembalikan label tombol pelunasan menjadi 'Pay Now' agar selaras dan konsisten dengan halaman lain.

Perubahan:
- `lib/ui/history_page.dart`:
  * Menggunakan `GoogleFonts.plusJakartaSans` eksplisit dengan `FontWeight.w600` (SemiBold) pada tab filter `_HistoryFilters` dan teks tanggal/waktu `order.date`.
  * Merapatkan jarak antar baris rincian `_HistoryDetailRow` menjadi 6 dp dan jarak ke tombol menjadi 8 dp.
  * Mengubah corner radius kontainer rincian `_HistoryDetailRow` menjadi 10 dp.
  * Mengubah label tombol pelunasan di `_HistoryCard` menjadi `'Pay Now'` dengan `borderRadius: 8` dan ikon `Icons.arrow_forward_rounded`.
- `test/widget_test.dart`:
  * Mengembalikan ekspektasi pencarian tombol pelunasan menjadi 'Pay Now'.
- `docs/design-specs/history.md`:
  * Diperbarui mencatat label tombol 'Pay Now' (radius 8), tanggal SemiBold, dan spasi kompak antar kartu rincian.

Verifikasi:
- `flutter analyze` — 0 error, 0 warning (bersih).
- `flutter test` — 34 test seluruhnya lulus.


## 29. Koreksi Presisi Corner Radius Filter Tab History ke Rounded Rectangle 10 dp (02 Nov 2026)

Task: Mengoreksi corner radius filter tabs `_HistoryFilters` ("Semua", "Sudah Lunas", "Belum Lunas") dari 20 dp (kapsul/oval) menjadi rounded rectangle 10 dp persis sesuai analisis piksel pada gambar acuan desain `docs/history.png`.

Akar Masalah:
- Sebelumnya pada commit `9eb032a` dan `7e048f1`, corner radius filter tabs diset ke `BorderRadius.circular(20)`. Dengan tinggi tombol 38 dp, radius 20 dp menghasilkan bentuk kapsul/stadium oval penuh.
- Berdasarkan verifikasi piksel langsung pada `docs/history.png` (tinggi tombol 36 px pada canvas 437 px), kurva sudut tombol dimulai 10 piksel dari sisi atas dan kiri, yang membuktikan radius aslinya adalah rounded rectangle 10 dp (bukan kapsul bulat).

Perubahan:
- `lib/ui/history_page.dart`:
  * Mengembalikan `borderRadius` pada `InkWell` dan `BoxDecoration` `_HistoryFilters` menjadi `BorderRadius.circular(10)`.
- `docs/design-specs/history.md`:
  * Memperbarui spesifikasi tab filter menjadi `radius 10`.

Verifikasi:
- `flutter analyze` — 0 error, 0 warning (bersih).
- `flutter test` — 34 test seluruhnya lulus.


## 30. Penyesuaian Corner Radius Filter Tab History Menjadi 12 dp (02 Nov 2026)

Task: Menyesuaikan corner radius filter tabs _HistoryFilters di halaman History menjadi 12 dp sesuai spesifikasi final dari pengguna.

Perubahan:
- lib/ui/history_page.dart:
  * Mengubah borderRadius pada InkWell dan BoxDecoration _HistoryFilters menjadi BorderRadius.circular(12).
- docs/design-specs/history.md:
  * Memperbarui spesifikasi filter tab menjadi radius 12.

Verifikasi:
- flutter analyze — 0 error, 0 warning (bersih).
- flutter test — 34 test seluruhnya lulus.

## 31. Ringkasan 1 Baris Hari Pesanan di Kartu History (08 Des 2026)

Task: Memperbaiki tampilan kartu riwayat (`_HistoryCard`) agar daftar hari dari Firebase RTDB tidak lagi dipecah menjadi beberapa baris peach terpisah, melainkan digabung dalam 1 baris ringkas sesuai desain referensi.

Perubahan:
- `lib/ui/history_page.dart`:
  * Mengganti loop `for (final day in order.days)` pada `_HistoryCard` dengan 1 `_HistoryDetailRow` memakai helper `formatHistoryDaysSummary(order.days)` (contoh: `Katering (5 hari) · Senin–Jumat` atau `Katering (2 hari) · Senin, Selasa`, dan tetap mempertahankan string ringkasan legacy/demo tanpa dibungkus ganda).
  * Menambahkan `maxLines: 2` + `TextOverflow.ellipsis` pada `_HistoryDetailRow` agar aman terhadap overflow.

Verifikasi:
- `flutter analyze` — 0 issues.
- `flutter test` — 63 test lulus.

## 32. Routing Pay Now di History ke Checkout & Penyeragaman Label Confirm Order (08 Des 2026)

Task: Mengarahkan tombol `Pay Now` pada kartu pesanan belum lunas di halaman `History` langsung ke halaman `Checkout` (beserta pelunasan spesifik `orderId` di RTDB) dan menyamakan label tombol utama di halaman `Order` menjadi `Confirm Order` untuk `Pay Now` maupun `Pay Later`.

Perubahan:
- `lib/ui/history_page.dart`: Tombol `Pay Now` kini memanggil `prepareDebtPayment(order.amount, targetWeek: order.week, targetOrderId: order.id)` dan membuka `/checkout`.
- `lib/ui/demo_state.dart` & `lib/providers/order_provider.dart`: Menambahkan `id` pada `DemoHistoryOrder`, `debtTargetOrderId` + `clearDebtPayment()` pada `DemoOrderState`/`DemoOrderNotifier`, serta memanggil `DatabaseService.markPaid(targetOrderId)` saat pelunasan tagihan dari `History` agar status pesanan di RTDB otomatis berubah menjadi lunas sekaligus mengurangi saldo hutang.
- `lib/ui/order_page.dart`: Menyamakan label tombol sticky bar menjadi `Confirm Order` untuk kedua metode pembayaran (`Pay Now` & `Pay Later`) serta membersihkan state tagihan lama sebelum checkout.
- `lib/ui/checkout_page.dart`: Mencegah snackbar aksi Pay Later muncul saat transaksi adalah pelunasan hutang.

Verifikasi:
- `flutter analyze` — 0 issues.
- `flutter test` — 63 test lulus.

## 33. Tahap 1 Web — Fondasi PWA, Role-Aware Admin Routing & AdminShell (09 Des 2026)

Task: Menyiapkan fondasi Flutter Web (PWA) dan Web Admin Dashboard sesuai rancangan OpenPencil tanpa menyentuh deployment Hosting (hosting disiapkan mandiri oleh pengguna).

Perubahan:
- `web/index.html` & `web/manifest.json`: Menyelaraskan judul, deskripsi, theme color `#9E003A`, background `#FFF8F3`, dan `orientation: any` untuk PWA Dian Catering.
- `lib/providers/admin_provider.dart`: Menstabilkan `adminRoleCacheProvider` menjadi 1 instance `AdminRoleCache` dengan sinkronisasi `ref.listen` ke `authStateProvider` dan `currentUserProfileProvider`.
- `lib/ui/admin/admin_shell.dart` & `lib/ui/admin/admin_placeholder_page.dart`: Membuat shell sidebar warm cream `#FFF2E0` (hanya 4 menu operasional: Overview, Pesanan, Absensi ambil, Menu mingguan), tombol `Tampilan member`, responsif drawer, serta pemicu rahasia **ketuk logo `Dian Catering` 5×** menuju `/admin/finance`.
- `lib/router.dart` & `lib/ui/auth_page.dart`: Menambahkan route `/admin/overview`, `/admin/orders`, `/admin/attendance`, `/admin/menu`, `/admin/finance` dengan route guard non-admin → `/home` dan auto-redirect pasca-login `admin` → `/admin/overview`.

Verifikasi:
- `flutter analyze` — 0 issues.
- `flutter test` — 63 test lulus.
- `flutter build web` — sukses.

## 34. Tahap 2 Web — Web Member Responsif (Mobile PWA & Desktop 2 Kolom) (09 Des 2026)

Task: Membuat halaman member otomatis adaptif pada layar lebar (`≥ 900px`) mengikuti desain OpenPencil sambil mempertahankan 100% tampilan mobile (`< 900px`) saat dibuka dari HP/mobile browser.

Perubahan:
- `lib/ui/main_shell.dart`: Menambahkan `_DesktopTopNav` warm cream `#FFF2E0` (wordmark `Dian Catering`, 4 tab navigasi aktif maroon `#9E003A`, tombol kembali `← Web Admin` khusus akun admin, dan avatar inisial) untuk layar `≥ 900px`, sementara `< 900px` tetap memakai bottom navigation 64dp.
- `lib/ui/home_page.dart`: Menambahkan `_HomeDesktopLayout` (`maxWidth: 1120`, kiri 380px: `_DebtCard`, `_RequestCard`, aturan pemesanan; kanan: galeri 5 hari `Menu minggu ini` dengan foto `CachedNetworkImage` dan sorotan hari ini `#FAECEA`).
- `lib/ui/order_page.dart`: Menambahkan layout 2 kolom desktop (`maxWidth: 1120`, kiri: `Select Days` + `Payment Method` berdampingan; kanan: `_DesktopOrderSummaryCard` dengan header `#FFF2E0`, total tabular, tombol `Confirm Order`, dan info cut-off 21:30 WIB).
- `lib/ui/history_page.dart`, `lib/ui/profile_page.dart`, `lib/ui/checkout_page.dart`: Memusatkan konten pada layar lebar (`maxWidth: 820` / `640`) dan menyembunyikan `DemoTopBar` duplikat saat desktop Top Nav aktif.

Verifikasi:
- `flutter analyze` — 0 issues.
- `flutter test` — 63 test lulus.


## 35. Tahap 3 Web — Web Admin Overview, Pesanan & ACC Pay Later Real-time (09 Des 2026)

Task: Membangun halaman operasional utama Web Admin (`/admin/overview` dan `/admin/orders`) beserta dialog pencatatan pesanan manual, terhubung real-time ke Firebase Realtime Database.

Perubahan:
- `lib/ui/admin/admin_metrics.dart`: Helper murni untuk format Rupiah, label minggu/hari Indonesia, ringkasan hari pesanan, klasifikasi status (`pendingAcc`, `unpaidApproved`, `paid`, `rejected`), dan agregasi metrik dapur mingguan (`computeAdminOverviewMetrics`).
- `lib/ui/admin/admin_overview_page.dart`: Strip 4 metrik operasional terpadu (Porsi hari ini, Menunggu ACC, Produksi minggu ini, Tagihan belum lunas), grafik bar produksi Senin–Jumat + rekap nampan per tingkat (X/XI/XII), banner cepat serah terima, dan antrean ACC Pay Later real-time dengan aksi `ACC`, `Tolak`, dan tombol chat WhatsApp.
- `lib/ui/admin/admin_orders_page.dart`: Filter pill (`Semua`, `Pending ACC`, `Belum lunas`, `Lunas`, `Ditolak`), pencarian nama/kelas/hari, dropdown filter kelas, tampilan tabel desktop responsif & daftar ringkas untuk layar kecil, serta tombol `ACC`, `Tolak`, dan `Tandai lunas`.
- `lib/ui/admin/manual_order_dialog.dart`: Dialog `+ Pesanan manual` untuk siswa terdaftar maupun input manual (dengan validasi plafon Rp 100.000 otomatis untuk Pay Later).
- `lib/ui/admin/admin_shell.dart` & `lib/router.dart`: Menghubungkan `/admin/overview` dan `/admin/orders?filter=...` serta menampilkan badge live jumlah pengajuan Pending ACC pada menu sidebar `Pesanan` (baik mode expand maupun minimize).
- `test/admin_metrics_test.dart`: Menambahkan 5 unit test kalkulasi metrik & klasifikasi status pesanan admin.

Verifikasi:
- `flutter analyze` — 0 issues.
- `flutter test` — 68 test lulus.


## 36. Tahap 4 Web — Web Admin Absensi Ambil + Menu Mingguan & Bank Template Lauk (09 Des 2026)

Task: Membangun halaman Absensi Pengambilan Box harian (`/admin/attendance`) serta halaman Kelola Menu Mingguan & Bank Template Lauk (`/admin/menu`) dengan sinkronisasi real-time Firebase RTDB dan upload foto menu.

Perubahan:
- `lib/ui/admin/admin_attendance_page.dart`: Switcher hari Senin–Jumat dengan jumlah box per hari, progress bar serah terima, rekap nampan interaktif per tingkat (`X`, `XI`, `XII`), filter status & pencarian siswa, checklist 1-klik real-time (`/attendance/{weekKey}/{day}/{orderId}`), serta tombol `Tandai semua diambil`.
- `lib/ui/admin/admin_menu_page.dart`: Daftar jadwal aktif Senin–Jumat yang tersinkron real-time ke aplikasi/web siswa (`/menus/{day}`), dialog ubah menu & upload foto ke Firebase Storage (`menu_photos/...`), Bank Template Lauk (`/menu_templates`), aksi `Pasang ke hari`, `Salin 5 menu minggu ini`, dan rotasi cepat `Rolling 5 hari`.
- `lib/models/menu.dart` & `lib/providers/menu_provider.dart`: Menambahkan model `MenuTemplate`, `CateringDayMenu.copyWith`, dan mengubah `weeklyMenuProvider` menjadi stream real-time `watchWeeklyMenu()`.
- `lib/router.dart`: Menghubungkan `/admin/attendance` dan `/admin/menu`.
- `test/admin_metrics_test.dart`: Menambahkan 3 unit test baru untuk `weekStorageKey`, `computeAttendanceForDay`, dan serialisasi `MenuTemplate`.

Verifikasi:
- `flutter analyze` — 0 issues.
- `flutter test` — 71 test lulus.


## 37. Tahap 5 Web — Arsitektur 3 Role (Member / Admin Dapur / Super Owner) & Dashboard Super Owner Penuh (09 Des 2026)

Task: Memisahkan role `owner` dari `admin` secara penuh sehingga akun Super Owner langsung masuk ke Dashboard Super Owner sendiri (`/owner/*`) dengan fitur Finansial, Kelola Akun & Role, Log Aktivitas (Audit Log), dan Pengaturan Bisnis & Keamanan Layar.

Perubahan:
- `lib/models/user.dart` & `lib/models/owner_models.dart`: Menambahkan `UserRole.owner` (`user`, `admin`, `owner`) serta model `KitchenExpense`, `AuditLogEntry`, `BusinessSettings`, dan `OwnerLockConfig`.
- `lib/ui/owner/owner_metrics.dart`: Kalkulasi finansial 4 minggu terakhir (`computeOwnerFinanceSummary`) dan pure-Dart SHA-256 `hashOwnerPassword` tanpa dependency tambahan.
- `lib/ui/owner/owner_shell.dart`: Shell khusus Super Owner dengan sidebar krem hangat `#FFF2E0` collapsible (`252px` ↔ `76px`), 4 menu utama (`Finansial`, `Akun & Role`, `Log Aktivitas`, `Pengaturan`), pintasan cepat ke `Dashboard Dapur` & `Tampilan Member`, serta layar kunci privasi underline-input dengan auto-lock (default 5 menit).
- `lib/ui/owner/owner_finance_page.dart`: Strip 4 metrik finansial (Omzet, Modal, Laba bersih & margin, Piutang aktif), grafik perbandingan 4 minggu (Omzet/Modal/Laba), dan buku kas belanja modal dapur (`/expenses`).
- `lib/ui/owner/owner_users_page.dart`: Manajemen seluruh akun terdaftar dengan filter role, pencarian, proteksi agar Owner tidak menurunkan role sendiri, dan ubah role langsung (`user` / `admin` / `owner`).
- `lib/ui/owner/owner_logs_page.dart`: Audit Log real-time (`/audit_logs`) seluruh aksi Admin Dapur & Super Owner dengan filter kategori (`Pesanan`, `Menu`, `Finansial`, `Akun`, `Pengaturan`) dan pencarian.
- `lib/ui/owner/owner_settings_page.dart`: Pengaturan operasional bisnis (WA Admin, harga/box, plafon Pay Later, jam cut-off, durasi auto-lock) dan pengaturan password kunci layar Owner.
- `lib/router.dart`, `lib/ui/auth_page.dart`, `lib/ui/admin/admin_shell.dart`, `lib/ui/main_shell.dart`: Redirect otomatis pasca-login (`owner` → `/owner/finance`, `admin` → `/admin/overview`, `user` → `/home`), proteksi route `/owner/*` khusus `owner`, serta pencatatan Audit Log otomatis di seluruh mutasi pesanan & menu.
- `test/user_role_test.dart` & `test/owner_metrics_test.dart`: Memperbarui test 3 role dan menambahkan unit test finansial, SHA-256 hash, dan serialisasi model Owner.

Verifikasi:
- `flutter analyze` — 0 issues.
- `flutter test` — 74 test lulus.
- `flutter build web` — sukses.


## 38. Perbaikan Upload Foto Menu & Profil Tanpa Firebase Storage (SmartImage + Base64) (10 Des 2026)

Task: Memperbaiki kegagalan upload foto menu & profil di Web/Mobile (Spark Plan tanpa Firebase Storage) dengan widget `SmartImage` yang mendukung baik URL `https://...` maupun Base64 Data URI (`data:image/...`) secara mulus.

Perubahan:
- `lib/widgets/smart_image.dart`: Widget `SmartImage` dengan cache decoding Base64 in-memory (`decodeDataUriImage`) dan fallback `CachedNetworkImage` untuk URL eksternal.
- `lib/services/image_upload_service.dart`: Mengubah `pickAndUpload()` & `pickAndUploadMenuPhoto()` agar mengompresi/mengecilkan dimensi gambar dan mengembalikan Data URI Base64 yang ringan di RTDB (0 masalah CORS, 0 biaya Blaze).
- `lib/ui/admin/admin_menu_page.dart`, `lib/ui/home_page.dart`, `lib/ui/order_page.dart`, `lib/ui/profile_page.dart`, `lib/ui/edit_profile_page.dart`: Memasang `SmartImage` dan memisahkan state `_uploadedDataUri` dari kotak `URL foto` di dialog admin agar input tetap responsif.
- `test/smart_image_test.dart`: Menambahkan 3 unit test untuk deteksi MIME, encode Data URI, dan decode Base64.

Verifikasi:
- `flutter analyze` — 0 issues.
- `flutter test` — 77 test lulus.
