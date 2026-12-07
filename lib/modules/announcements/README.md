# Announcements

Pemilik modul **Enzo Susilo (2506584382)**.

Announcements menampilkan pengumuman resmi Minlife Community dari database Django di PWS. Semua pengguna bisa membuka daftar dan detail, mencari berdasarkan judul atau isi, dan mengurutkan hasil berdasarkan tanggal pembuatan. Moderator dengan izin Django yang sesuai bisa membuat, mengubah, dan menghapus pengumuman dari aplikasi Android.

[Desain mobile di Figma](https://www.figma.com/design/ptn4Y1sG1rTsRl7YrGrf7C/Minlife-Mobile?node-id=2026-442) · [Kontrak API Django](https://github.com/PBP-B-Kelompok-1/minlife-community/blob/main/announcements/API.md)

## Struktur modul

Pembagian `data/`, `models/`, dan `ui/` mengikuti pola modul Posts. `ApiClient`, `BasePage`, dan tema Flutter dipakai bersama modul lain. Daftar dan detail langsung terdaftar di GoRouter. State daftar seperti pencarian, urutan, halaman, dan kartu yang terbuka berada di `State<AnnouncementsPage>`. [Panduan struktur Posts](../posts/KETERANGAN.md) · [Panduan Flutter](https://docs.flutter.dev/app-architecture/guide)

| File | Tanggung jawab |
| --- | --- |
| [`routes.dart`](routes.dart) | Mendaftarkan `/announcements` dan `/announcements/:id`, serta memilih sesi pengguna untuk Android. |
| [`models/announcement.dart`](models/announcement.dart) | Mengubah JSON DRF menjadi model pengumuman, hasil halaman, dan izin aksi. |
| [`data/announcements_repository.dart`](data/announcements_repository.dart) | Mengirim request CRUD melalui `ApiClient`, meneruskan filter, dan mengolah respons. |
| [`data/announcement_session.dart`](data/announcement_session.dart) | Mengambil sesi Django dari `CookieRequest` dan menyiapkan cookie serta header CSRF. |
| [`ui/announcements_page.dart`](ui/announcements_page.dart) | Memuat daftar, detail, dan izin aksi serta mengatur pencarian, pagination, dan konfirmasi hapus. |
| [`ui/announcement_form.dart`](ui/announcement_form.dart) | Form tambah dan edit dengan validasi, status penyimpanan, dan pesan error. |
| [`ui/announcement_widgets.dart`](ui/announcement_widgets.dart) | Layout, kartu pengumuman, dan feedback error yang dipakai ulang. |

## Alur data

```text
Tindakan pengguna → widget → AnnouncementsRepository → ApiClient → Django REST Framework
Respons JSON → model Dart → FutureBuilder → daftar, detail, atau pesan error
```

Daftar mengambil lima pengumuman per halaman. Search menunggu 300 ms setelah ketikan terakhir sebelum meminta hasil ke server. Ketika moderator selesai membuat pengumuman, daftar kembali ke halaman pertama dengan urutan terbaru supaya pengumuman baru langsung terlihat. [Tutorial PBP tentang networking](https://pbp-fasilkom-ui.github.io/ganjil-2026/docs/tutorial-8) · [Tutorial PBP tentang form](https://pbp-fasilkom-ui.github.io/ganjil-2026/docs/tutorial-7)

| Method dan endpoint | Kegunaan |
| --- | --- |
| `GET /api/v1/announcements/` | Daftar publik dengan `q`, `sort`, `page`, dan `page_size`. |
| `GET /api/v1/announcements/<id>/` | Detail publik berdasarkan UUID. |
| `GET /api/v1/announcements/capabilities/` | Mengambil izin `can_create`, `can_change`, dan `can_delete` untuk mengatur tombol. |
| `POST /api/v1/announcements/` | Membuat pengumuman dengan `title` dan `content`. |
| `PATCH /api/v1/announcements/<id>/` | Menyimpan perubahan judul dan isi. |
| `DELETE /api/v1/announcements/<id>/` | Menghapus pengumuman dan mengembalikan HTTP 204. |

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

## Status notifikasi Firebase

Backend Django sudah memiliki endpoint subscribe dan unsubscribe berbasis Firebase Installation ID (FID). Integrasi Flutter dan penerimaan push Android masih perlu dikerjakan dan diuji. Untuk melanjutkan, daftarkan aplikasi Android pada proyek Firebase yang dipakai Django, pastikan ID aplikasi sesuai, lalu uji dengan dua akun pada lingkungan uji. Akun moderator membuat pengumuman dan akun penerima yang sudah opt-in memeriksa push serta pembukaan detail. [Kontrak notifikasi backend](https://github.com/PBP-B-Kelompok-1/minlife-community/blob/main/announcements/API.md#notifications) · [Panduan Firebase untuk Flutter](https://firebase.google.com/docs/cloud-messaging/flutter/get-started)

## Penggunaan AI

OpenAI Codex digunakan untuk membaca brief dan frame Figma, memeriksa kontrak API serta struktur Posts, membantu implementasi Flutter, menjalankan pemeriksaan, dan menyusun dokumentasi modul. Prompt meminta alur yang dekat dengan tutorial PBP, integrasi dengan `ApiClient` tim, daftar dengan pagination, serta commit konvensional bertahap.

Pemeriksaan otomatis di atas mencakup kode Flutter yang diuji dan API Django. Pengujian CRUD dari perangkat Android, penerimaan push Firebase, serta review kode oleh pemilik modul dan rekan tim masih perlu dilakukan. [Catatan implementasi dan penggunaan AI pada backend](https://github.com/PBP-B-Kelompok-1/minlife-community/blob/main/announcements/IMPLEMENTATION_LOG.md)
