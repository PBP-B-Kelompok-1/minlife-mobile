# Announcements

Pemilik modul **Enzo Susilo (2506584382)**.

Announcements menampilkan pengumuman resmi Minlife Community dari database Django di PWS. Semua pengguna bisa membuka daftar dan detail, mencari berdasarkan judul atau isi, dan mengurutkan hasil berdasarkan tanggal pembuatan. Moderator dengan izin Django yang sesuai bisa membuat, mengubah, dan menghapus pengumuman dari aplikasi Android.

[Daftar di Figma](https://www.figma.com/design/ptn4Y1sG1rTsRl7YrGrf7C/Minlife-Mobile?node-id=2026-442) · [Snackbar sukses di Figma](https://www.figma.com/design/ptn4Y1sG1rTsRl7YrGrf7C/Minlife-Mobile?node-id=2026-556) · [Kontrak API Django](https://github.com/PBP-B-Kelompok-1/minlife-community/blob/main/announcements/API.md)

## Struktur modul

Pembagian `data/`, `models/`, dan `ui/` mengikuti pola modul Posts. `ApiClient`, `BasePage`, dan tema Flutter dipakai bersama modul lain. Daftar dan detail langsung terdaftar di GoRouter. State daftar seperti pencarian, urutan, halaman, dan kartu yang terbuka berada di `State<AnnouncementsPage>`. [Panduan struktur Posts](../posts/KETERANGAN.md) · [Panduan Flutter](https://docs.flutter.dev/app-architecture/guide)

| File | Tanggung jawab |
| --- | --- |
| [`routes.dart`](routes.dart) | Mendaftarkan `/announcements` dan `/announcements/:id`, serta memilih sesi pengguna untuk Android. |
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
| `POST /api/v1/announcements/` | Membuat pengumuman dengan `title` dan `content`. |
| `PATCH /api/v1/announcements/<id>/` | Menyimpan perubahan judul dan isi. |
| `DELETE /api/v1/announcements/<id>/` | Menghapus pengumuman dan mengembalikan HTTP 204. |
| `POST /api/v1/announcements/notifications/subscribe/` | Mendaftarkan FID Android yang mengaktifkan notifikasi. |
| `POST /api/v1/announcements/notifications/unsubscribe/` | Menghapus langganan FID dari akun yang sedang masuk. |

Di Android, modul mengambil `CookieRequest` bersama dari `Provider` saat modul Users menyediakannya. Pada branch ini, dialog **Sign in** di Announcements bisa dipakai untuk uji mandiri. API Django memeriksa cookie sesi, CSRF, dan izin moderator pada setiap operasi tulis.

## Cara menjalankan dan menguji

Jalankan dari root repo `minlife-mobile`. `ApiClient` menggunakan PWS Minlife secara default. Gunakan `--dart-define=API_BASE_URL=...` saat perlu mengarah ke backend uji.

```powershell
flutter pub get
flutter run -d chrome
```

1. Buka **menu → announcements**. Coba cari kata yang ada dan kata yang menghasilkan daftar kosong. Ubah urutan, buka satu kartu, tekan **Show less**, lalu uji tombol halaman berikutnya dan sebelumnya.
2. Untuk CRUD, jalankan aplikasi di perangkat atau emulator Android dengan `flutter run`, lalu masuk menggunakan akun moderator di lingkungan uji. Periksa bahwa judul atau isi kosong ditolak. Buat pengumuman uji, cek bahwa ia muncul juga di situs Django, edit, lalu hapus melalui dialog konfirmasi.
3. Ulangi sebagai akun biasa. Daftar dan detail tetap bisa dibuka. Tombol tambah, edit, dan hapus mengikuti izin yang dikembalikan server.

Mode Chrome pada branch ini mendukung daftar dan detail publik. Daftar serta endpoint izin merespons HTTP 200 di PWS. `flutter analyze --no-pub lib/modules/announcements` bersih, lima tes Flutter yang sudah tersedia lulus, dan 26 tes API Announcements lulus pada database uji lokal. CRUD dari aplikasi Android masih perlu diverifikasi di perangkat atau emulator.

## Setup notifikasi Firebase di Android

1. Buka proyek Firebase yang dipakai Django Minlife. Di **Project settings → Your apps**, pilih atau daftarkan aplikasi Android dengan package name `com.example.minlife_mobile`, sesuai `applicationId` di Gradle. Jika tim mengganti `applicationId` untuk APK rilis, daftarkan ID rilis itu juga dan gunakan konfigurasi yang cocok.
2. Unduh `google-services.json` untuk aplikasi Android itu, lalu letakkan di `android/app/google-services.json`. File ini disiapkan lokal atau diinjeksi oleh build Bitrise. Simpan kredensial Firebase Admin di backend Django/PWS.
3. Jalankan `flutter run` di Android 7+ dengan Google Play services. Login sebagai akun penerima, tekan **Enable Notifications**, lalu izinkan notifikasi saat Android meminta. Tombol muncul untuk pengguna yang login di build Android dengan Firebase yang berhasil diinisialisasi.
4. Di lingkungan uji yang mengaktifkan `FIREBASE_PUSH_ENABLED`, gunakan akun moderator lain untuk membuat pengumuman. Coba terima push saat app di background, ketuk push untuk membuka detail, lalu ulangi saat app terbuka untuk mengecek snackbar **View**. Tekan **Disable Notifications** dan pastikan pengumuman berikutnya tidak terkirim ke perangkat itu.

Android mengirim Firebase Installation ID (FID) ke endpoint Django yang sudah dipakai web. Django mengirim push setelah pengumuman berhasil disimpan. Android menampilkan push sistem di background, sedangkan aplikasi yang sedang terbuka menampilkan snackbar dengan tombol **View**. Logout dari dialog Announcements menghapus langganan sebelum sesi diakhiri. Setelah modul Users digabungkan, alur logout bersama perlu memanggil pelepasan langganan yang sama sebelum cookie sesi dihapus.

Penerimaan push nyata perlu diverifikasi dengan `google-services.json` milik tim dan dua akun uji. [Kontrak notifikasi backend](https://github.com/PBP-B-Kelompok-1/minlife-community/blob/main/announcements/API.md#notifications) · [Setup Firebase Android](https://firebase.google.com/docs/android/setup) · [Registrasi FID dan penerimaan pesan](https://firebase.google.com/docs/cloud-messaging/flutter/get-started)

## Penggunaan AI

OpenAI Codex digunakan untuk membaca brief dan frame Figma, memeriksa kontrak API serta struktur Posts, membantu implementasi Flutter, menjalankan pemeriksaan, dan menyusun dokumentasi modul. Prompt meminta alur yang dekat dengan tutorial PBP, integrasi dengan `ApiClient` tim, daftar dengan pagination, serta commit konvensional bertahap.

Pemeriksaan otomatis di atas mencakup kode Flutter yang diuji dan API Django. Pengujian CRUD dari perangkat Android, penerimaan push Firebase, serta review kode oleh pemilik modul dan rekan tim masih perlu dilakukan. [Catatan implementasi dan penggunaan AI pada backend](https://github.com/PBP-B-Kelompok-1/minlife-community/blob/main/announcements/IMPLEMENTATION_LOG.md)
