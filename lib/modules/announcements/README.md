# Announcements

Pemilik modul **Enzo Susilo (2506584382)**.

Announcements menampilkan pengumuman resmi Minlife Community dari database Django. Semua pengguna bisa membuka daftar dan detail, mencari berdasarkan judul atau isi, dan mengurutkan hasil berdasarkan tanggal pembuatan. Moderator dengan izin Django yang sesuai bisa membuat, mengubah, dan menghapus pengumuman di Android dan di Flutter Web dengan backend yang mendukung sesi browser.

[Daftar di Figma](https://www.figma.com/design/ptn4Y1sG1rTsRl7YrGrf7C/Minlife-Mobile?node-id=2026-442) · [Snackbar sukses di Figma](https://www.figma.com/design/ptn4Y1sG1rTsRl7YrGrf7C/Minlife-Mobile?node-id=2026-556) · [Kontrak API Django](https://github.com/PBP-B-Kelompok-1/minlife-community/blob/main/announcements/API.md)

## Struktur modul

Pembagian `data/`, `models/`, dan `ui/` mengikuti pola modul Posts. `ApiClient`, `BasePage`, dan tema Flutter dipakai bersama modul lain. Daftar dan detail langsung terdaftar di GoRouter. State daftar seperti pencarian, urutan, halaman, dan kartu yang terbuka berada di `State<AnnouncementsPage>`. [Panduan struktur Posts](../posts/KETERANGAN.md) · [Panduan Flutter](https://docs.flutter.dev/app-architecture/guide)

| File | Tanggung jawab |
| --- | --- |
| [`routes.dart`](routes.dart) | Mendaftarkan `/announcements` dan `/announcements/:id`, serta memakai sesi Users pada Android dan Web. |
| [`models/announcement.dart`](models/announcement.dart) | Mengubah JSON DRF menjadi model pengumuman, hasil halaman, dan izin aksi. |
| [`data/announcements_repository.dart`](data/announcements_repository.dart) | Mengirim request CRUD melalui `ApiClient`, meneruskan filter, dan mengolah respons. |
| [`data/announcement_session.dart`](data/announcement_session.dart) | Mengambil sesi Django dari `CookieRequest` dan menyiapkan cookie serta header CSRF. |
| [`data/announcement_push.dart`](data/announcement_push.dart) | Mendaftarkan FID Android, menyimpan status opt-in per akun, dan memproses pembukaan notifikasi. |
| [`ui/announcements_page.dart`](ui/announcements_page.dart) | Memuat daftar, detail, dan izin aksi serta mengatur pencarian, pagination, dan konfirmasi hapus. |
| [`ui/announcement_form.dart`](ui/announcement_form.dart) | Form tambah dan edit dengan validasi, status penyimpanan, dan pesan error. |
| [`ui/announcement_widgets.dart`](ui/announcement_widgets.dart) | Layout, kartu pengumuman, dan feedback error yang dipakai ulang. |

## Alur data

```text
Tindakan pengguna → widget → AnnouncementsRepository → ApiClient → Django REST Framework
Respons JSON → model Dart → FutureBuilder → daftar, detail, atau pesan error
```

Daftar mengambil lima pengumuman per halaman. Search menunggu 300 ms setelah ketikan terakhir sebelum meminta hasil ke server. Pengatur halaman tetap terlihat di bawah daftar jika hasilnya lebih dari satu halaman. Setelah moderator membuat pengumuman, daftar kembali ke halaman pertama dengan urutan terbaru dan snackbar menampilkan konfirmasi. [Tutorial PBP tentang networking](https://pbp-fasilkom-ui.github.io/ganjil-2026/docs/tutorial-8) · [Tutorial PBP tentang form](https://pbp-fasilkom-ui.github.io/ganjil-2026/docs/tutorial-7)

| Method dan endpoint | Kegunaan |
| --- | --- |
| `GET /api/v1/announcements/` | Daftar publik dengan `q`, `sort`, `page`, dan `page_size`. |
| `GET /api/v1/announcements/<id>/` | Detail publik berdasarkan UUID. |
| `GET /api/v1/announcements/capabilities/` | Mengambil izin `can_create`, `can_change`, dan `can_delete` untuk mengatur tombol. |
| `GET /api/v1/announcements/web-session/` | Mengambil ID akun dan token CSRF untuk sesi browser yang sudah login. |
| `POST /api/v1/announcements/` | Membuat pengumuman dengan `title` dan `content`. |
| `PATCH /api/v1/announcements/<id>/` | Menyimpan perubahan judul dan isi. |
| `DELETE /api/v1/announcements/<id>/` | Menghapus pengumuman dan mengembalikan HTTP 204. |
| `POST /api/v1/announcements/notifications/subscribe/` | Mendaftarkan FID Android yang mengaktifkan notifikasi. |
| `POST /api/v1/announcements/notifications/unsubscribe/` | Menghapus langganan FID dari akun yang sedang masuk. |

Di Android, Announcements memakai login dan `CookieRequest` bersama dari modul Users. Guest bisa membaca daftar dan detail. Akun yang login bisa mengaktifkan atau menonaktifkan push untuk perangkatnya. Tombol tambah, edit, dan hapus mengikuti hasil `capabilities`. Django memeriksa kembali sesi, CSRF, dan izin khusus tiap aksi tulis, sama seperti aturan akses di website.

## Cara menjalankan dan menguji

Jalankan dari root repo `minlife-mobile`. `flutter pub get` menyiapkan paket dari `pubspec.yaml` dengan versi yang dicatat di `pubspec.lock`. `ApiClient` menggunakan PWS Minlife secara default. Gunakan `--dart-define=API_BASE_URL=...` saat perlu mengarah ke backend uji.

```powershell
flutter pub get
flutter run -d chrome
```

1. Buka **menu → announcements**. Coba cari kata yang ada dan kata yang menghasilkan daftar kosong. Ubah urutan, buka satu kartu, tekan **Show less**, lalu uji tombol halaman berikutnya dan sebelumnya.
2. Untuk CRUD, jalankan aplikasi di perangkat atau emulator Android dengan `flutter run`, atau ikuti panduan Chrome lokal di bawah. Masuk menggunakan akun moderator di lingkungan uji. Periksa bahwa judul atau isi kosong ditolak. Buat pengumuman uji, cek bahwa ia muncul juga di situs Django, edit, lalu hapus melalui dialog konfirmasi.
3. Ulangi sebagai akun biasa. Daftar dan detail tetap bisa dibuka. Tombol tambah, edit, dan hapus mengikuti izin yang dikembalikan server.

Daftar serta endpoint izin merespons HTTP 200 di PWS. Jalankan `flutter analyze` dan `flutter test` untuk memeriksa Flutter, termasuk urutan pelepasan langganan sebelum logout. CRUD dari aplikasi Android masih perlu diverifikasi di perangkat atau emulator.

### Tes CRUD di Chrome dengan Django lokal

Jalankan dari repo Django yang sudah memasang dependensi dan punya akun moderator untuk pengujian.

```powershell
$env:PRODUCTION = 'FALSE'
$env:FIREBASE_PUSH_ENABLED = 'FALSE'
$env:FLUTTER_PREVIEW_ORIGIN = 'http://localhost:8766'
python manage.py migrate
python manage.py runserver localhost:8000
```

Jalankan dari repo Flutter dan gunakan origin yang sama dengan konfigurasi Django.

```powershell
flutter run -d chrome --web-port=8766 --dart-define=API_BASE_URL=http://localhost:8000
```

Login melalui modul Users, lalu buka Announcements. Tombol mengikuti izin dari Django. Uji Chrome dengan database lokal mencakup daftar publik serta tambah, edit, dan hapus sebagai moderator. Jika backend belum menyediakan endpoint `web-session/`, preview tetap menyediakan daftar dan detail publik. [Kontrak sesi Web di Django](https://github.com/PBP-B-Kelompok-1/minlife-community/blob/main/announcements/API.md)

## Setup notifikasi Firebase di Android

1. Buka proyek di Firebase Console yang sesuai dengan `FIREBASE_PROJECT_ID` di PWS. Di **Project settings → General → Your apps**, pilih app Android dengan package `com.kelompokb1.minlife_mobile` atau tekan **Add app → Android** untuk mendaftarkannya. Ambil package name dari `applicationId` di [`android/app/build.gradle.kts`](../../../android/app/build.gradle.kts). Nickname opsional, dan FCM ini tidak membutuhkan SHA-1.
2. Unduh `google-services.json` dari registrasi Android yang cocok dengan `applicationId`, lalu letakkan di `android/app/google-services.json` dengan nama persis tersebut. Jika ada file dari package lama, ganti dengan file baru. Gradle dan dependency Firebase sudah disiapkan di repo. Siapkan file ini di komputer pengembang atau di workflow Bitrise sebelum build. Gradle memasukkan konfigurasi ke APK, sehingga pengguna yang menginstal APK tinggal mengaktifkan notifikasi. Simpan kredensial Firebase Admin di Django/PWS.
3. Di Android 7+ dengan Google Play services, jalankan `flutter devices` lalu `flutter run -d <device-id>`. Login sebagai akun penerima, buka **Announcements → Enable Notifications**, dan izinkan notifikasi saat Android meminta. Tombol muncul setelah Firebase berhasil diinisialisasi dan akun dikenali Django.
4. Di lingkungan uji yang mengaktifkan `FIREBASE_PUSH_ENABLED`, gunakan akun moderator **lain** di website atau perangkat kedua untuk membuat pengumuman uji. Saat app penerima di background, ketuk notifikasi Android dan cek detail yang terbuka. Ulangi saat app terbuka untuk mengecek snackbar **View**. Tekan **Disable Notifications**, lalu buat pengumuman baru untuk memastikan perangkat berhenti menerima push. Ulangi opt-in, logout lewat **Profile**, dan cek hasil yang sama. Hapus data uji setelah selesai.

Android mendaftarkan Firebase Installation ID (FID) ke backend Django yang sama dengan website. Django mengirim push setelah pengumuman baru berhasil disimpan. Logout dari Profile melepas langganan perangkat untuk akun itu sebelum cookie sesi dihapus. Jika pelepasan langganan gagal, aplikasi menampilkan pesan agar pengguna bisa mencoba logout kembali.

Penerimaan push nyata perlu diverifikasi dengan `google-services.json` milik tim dan dua akun uji. [Kontrak notifikasi backend](https://github.com/PBP-B-Kelompok-1/minlife-community/blob/main/announcements/API.md#notifications) · [Setup Firebase Android](https://firebase.google.com/docs/android/setup) · [Registrasi FID dan penerimaan pesan](https://firebase.google.com/docs/cloud-messaging/flutter/get-started)

## Penggunaan AI

Enzo menggunakan OpenAI Codex untuk membaca brief dan Figma, memeriksa kontrak API serta struktur Posts, membantu implementasi Flutter, menjalankan tes, dan menyusun dokumentasi. Prompt mengacu ke alur tutorial PBP dan meminta pemakaian `ApiClient` tim, pagination, serta commit konvensional bertahap.

### Keterbatasan dan koreksi

- **Cakupan preview Chrome.** Panduan awal dari Codex belum menjelaskan bahwa Announcements di Chrome saat itu hanya menyediakan daftar dan detail publik. Enzo mencoba login sebagai superuser dan melaporkan bahwa tombol **Add Announcement** tetap tidak muncul. Pemeriksaan route `kIsWeb` mengonfirmasi penyebabnya. Sesi browser kemudian disambungkan ke Django dan CRUD diperiksa ulang di Chrome dengan database lokal.
- **Logout setelah integrasi Users.** Implementasi awal melepas langganan push dari tombol sign-out mandiri Announcements. Setelah modul Users digabung, pemeriksaan alur Profile menemukan bahwa logout bersama melewati langkah tersebut. Codex membantu menghubungkan pelepasan langganan sebelum cookie sesi dihapus. Dua tes regresi memeriksa urutan request dan memastikan sesi masih tersedia untuk mencoba lagi jika pelepasan gagal.
- **Batas pemeriksaan Firebase.** Enzo mendaftarkan package Android baru di Firebase dan memasang `google-services.json`. Gradle kemudian diperiksa untuk memastikan konfigurasi yang terpilih cocok dengan package baru. Hasil Gradle membuktikan pemrosesan konfigurasi saat build. Penerimaan push, pembukaan detail dari push, dan CRUD moderator masih perlu dibuktikan dengan tes di perangkat.

[Catatan implementasi dan penggunaan AI pada backend](https://github.com/PBP-B-Kelompok-1/minlife-community/blob/main/announcements/IMPLEMENTATION_LOG.md)
