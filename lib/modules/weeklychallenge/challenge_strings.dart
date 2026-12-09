/// All user-visible text for the Weekly Challenge module (Indonesian).
///
/// Sources:
/// - "WEBSITE" strings are copied verbatim from the Django templates, so the
///   mobile app and the website stay consistent.
/// - "PROPOSED" strings are not hard-coded on the website (Django generates
///   them from model metadata, or they only exist on mobile). Change them here
///   if you want different wording; no other file needs to change.
class ChallengeStrings {
  const ChallengeStrings._();

  // ---------------------------------------------------------------- titles
  // WEBSITE
  static const String productName = 'Weekly Challenge';
  static const String listTitle = 'Daftar Weekly Challenge';
  static const String createTitle = 'Buat Weekly Challenge';
  static const String editTitle = 'Edit Weekly Challenge';
  static const String communityName = 'Komunitas Minlife';
  static const String listSubtitle =
      'Temukan challenge aktif, yang akan datang, dan arsip sebelumnya.';

  static String challengeNumber(int id) => 'Weekly Challenge #$id';

  // ------------------------------------------------------- status and filter
  // WEBSITE
  static const String statusOpen = 'Sedang berlangsung';
  static const String statusUpcoming = 'Akan datang';
  static const String statusPast = 'Selesai';
  static const String statusAll = 'Semua';
  static const String searchLabel = 'Cari challenge';
  static const String statusLabel = 'Status challenge';
  static const String searchHint = 'Cari berdasarkan judul...';
  static const String searchButton = 'Cari';

  // ----------------------------------------------------- current challenge page
  // WEBSITE
  static const String createChallenge = 'Buat challenge';
  static const String challengeDetail = 'Detail challenge';
  static const String timelineLabel = 'Jadwal challenge selama tujuh hari';
  static const String challengeTag = 'Tag challenge:';
  static const String challengeTagValue = '#Weekly Challenge';
  static const String shareProgress = 'Bagikan progres';
  static const String loginToJoin = 'Masuk untuk ikut';
  static const String alreadySubmitted =
      'Kamu sudah mengirim progres minggu ini.';
  static const String goalTitle = 'Tujuan challenge';
  static const String progressTitle = 'Progres minggu ini';
  static const String progressSubtitle = 'Lihat cerita dari anggota komunitas.';
  static const String noPhoto = 'Tidak ada foto untuk progres ini';
  static const String viewPost = 'Lihat post';
  static const String noSubmissionsThisWeek = 'Belum ada progres minggu ini.';
  static const String beFirstToShare =
      'Jadilah yang pertama membagikan perjalananmu.';
  static const String noActiveChallenge = 'Belum ada challenge aktif';
  static const String noActiveChallengeBody =
      'Challenge mingguan berikutnya akan muncul di sini. '
      'Sementara itu, kamu tetap bisa berbagi cerita di komunitas.';
  static const String exploreCommunity = 'Jelajahi komunitas';
  static const String upcomingChallenges = 'Challenge akan datang';
  static const String pastChallenges = 'Challenge sebelumnya';
  static const String seeAll = 'Lihat semua';
  static const String exploreAllChallenges = 'Jelajahi semua challenge';

  static String submissionsShared(int count) => '$count progres dibagikan';
  static String submissionsCount(int count) => '$count progres';
  static String dayTitle(int day, String title) => 'Hari $day: $title';
  static String byUser(String username) => 'oleh $username';
  static String scoreLabel(int score) => 'Skor $score';

  // ------------------------------------------------------------- list screen
  // WEBSITE
  static const String startPrefix = 'Mulai';
  static const String viewDetail = 'Lihat detail';
  static const String edit = 'Edit';
  static const String delete = 'Hapus';
  static const String previous = 'Sebelumnya';
  static const String next = 'Berikutnya';
  static const String emptyList = 'Tidak ada challenge yang cocok.';
  static const String emptyListHint =
      'Coba ubah status atau kata kunci pencarian.';

  static String startsOn(String date) => 'Mulai $date.';
  static String pageOf(int page, int total) => 'Halaman $page dari $total';

  // ----------------------------------------------------------- detail screen
  // WEBSITE
  static const String allChallenges = 'Semua challenge';
  static const String aboutChallenge = 'Tentang challenge';
  static const String goal = 'Tujuan';
  static const String period = 'Periode:';
  static const String tag = 'Tag:';
  static const String badgeTitle = 'Badge challenge';
  static const String dailyTasks = 'Tugas harian';
  static const String noTasks = 'Belum ada tugas harian untuk challenge ini.';
  static const String leaderboardTitle = 'Submission dan leaderboard';
  static const String scoreExplanation =
      'Skor dihitung dari upvote dikurangi downvote.';
  static const String sortLabel = 'Urutkan';
  static const String sortTopScore = 'Skor tertinggi';
  static const String sortNewest = 'Terbaru';
  static const String noSubmissions =
      'Belum ada submission untuk challenge ini.';
  // PROPOSED (shown while an open challenge is still revealing daily tasks)
  static const String nextTasksOpenDaily =
      'Tugas berikutnya akan terbuka setiap hari.';

  static String badgeThreshold(int threshold) =>
      'Butuh skor $threshold untuk mendapat badge.';

  // ------------------------------------------------------------ form screen
  // WEBSITE
  static const String moderatorOnly = 'Untuk moderator';
  static const String editIntro =
      'Perbarui detail atau tugas harian challenge ini.';
  static const String createIntro =
      'Tentukan tema dan rentang tanggal, lalu tambahkan tugas harian untuk komunitas.';
  static const String infoSection = 'Informasi challenge';
  static const String durationNote =
      'Challenge berlangsung 7 hari, berakhir 6 hari setelah tanggal mulai.';
  static const String tasksSection = 'Tugas harian';
  static const String tasksNote =
      'Tambahkan hingga tujuh tugas. Setiap hari hanya boleh memiliki satu tugas.';
  static const String taskRemovedNote =
      'Tugas ini akan dihapus saat challenge disimpan.';
  static const String cancel = 'Batal';
  static const String saveChanges = 'Simpan perubahan';
  static const String saveChallenge = 'Simpan challenge';
  static const String addTask = 'Tambah tugas';
  static const String restoreTask = 'Pulihkan tugas';
  static const String removeTask = 'Hapus tugas';
  static const String overlapError =
      'Rentang tanggal challenge tidak boleh tumpang tindih dengan challenge lain.';

  static String taskLabel(int number) => 'Tugas $number';

  // PROPOSED (the website generates these labels from Django model fields)
  static const String fieldTitle = 'Judul';
  static const String fieldBackground = 'Latar belakang masalah';
  static const String fieldDescription = 'Deskripsi';
  static const String fieldGoal = 'Tujuan';
  static const String fieldThreshold = 'Skor minimum untuk badge';
  static const String fieldWeekStart = 'Tanggal mulai';
  static const String fieldTaskTitle = 'Judul tugas';
  static const String fieldTaskDescription = 'Deskripsi tugas';
  static const String fieldTaskDay = 'Hari ke-';

  // -------------------------------------------------------- delete confirmation
  // WEBSITE
  static const String moderatorConfirmation = 'Konfirmasi moderator';
  static const String deleteQuestion = 'Hapus challenge?';
  static const String deleteConfirm = 'Hapus challenge';
  static const String deleteProtected =
      'Challenge tidak dapat dihapus karena masih digunakan.';

  static String deleteBody(String title) =>
      'Challenge $title dan submission terkait akan dihapus. '
      'Badge yang sudah diperoleh tetap dipertahankan.';

  // ------------------------------------------------------ errors from the web
  // WEBSITE
  static const String errorForbidden =
      'Kamu tidak punya izin untuk tindakan ini.';
  static const String errorNotFound = 'Data tidak ditemukan.';
  static const String errorGeneric = 'Terjadi kesalahan. Coba lagi.';

  // ----------------------------------------------------------- mobile only
  // PROPOSED (these only exist in the app)
  static const String retry = 'Coba lagi';
  static const String loading = 'Memuat...';
  static const String loadMore = 'Muat lebih banyak';
  static const String errorLoginRequired = 'Masuk untuk melanjutkan.';
  static const String errorNetwork =
      'Tidak dapat terhubung ke server. Periksa koneksi internetmu.';
  static const String errorValidation =
      'Periksa kembali isian formulir yang bertanda merah.';
  static const String savedSuccess = 'Challenge berhasil disimpan.';
  static const String deletedSuccess = 'Challenge berhasil dihapus.';
  static const String lockedChallenge = 'Challenge ini belum dimulai.';
  static const String lockedTask =
      'Tugas ini akan terbuka pada hari yang sesuai.';
  static const String login = 'Masuk';

  // Client-side validation messages
  static const String validationRequired = 'Wajib diisi.';
  static const String validationThreshold =
      'Skor minimum harus berupa angka minimal 1.';
  static const String validationDate = 'Pilih tanggal mulai.';
  static const String validationTaskDay = 'Hari harus antara 1 dan 7.';
  static const String validationDuplicateDay =
      'Setiap hari hanya boleh memiliki satu tugas.';
  static const String validationMaxTasks = 'Maksimal tujuh tugas.';

  static String validationMaxLength(int max) => 'Maksimal $max karakter.';
}
