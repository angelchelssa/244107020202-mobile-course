# Skenario Pengujian — Fitur Daftar Tugas Kampus (Minggu 12)

Dokumen ini mencatat rancangan perilaku yang diuji mulai dari aturan domain murni, komunikasi asinkron melalui repository, interaksi widget, hingga alur integrasi end-to-end pada perangkat/emulator.

---

## 1. Daftar Skenario Perilaku Utama

| ID | Kategori | Skenario | Masukan / Kondisi Awal | Hasil yang Diharapkan | Jenis Test |
|----|----------|----------|------------------------|-----------------------|------------|
| S-01 | **Kasus Sukses** | Menambahkan judul tugas yang valid | Input `"   Susun Widget Test   "` | Spasi tepi dihapus (`"Susun Widget Test"`), tersimpan ke repository, tampil di daftar, dan kolom input dikosongkan | Unit & Widget |
| S-02 | **Kasus Tepi (Edge Case)** | Input kosong, hanya spasi/tab, batas bawah (< 3 vs 3 karakter), dan batas atas (100 vs 101 karakter) | `""`, `"   "`, `"UI"`, `"UTS"`, `'a' * 100`, `'a' * 101` | `< 3` dan `> 100` ditolak dengan pesan spesifik tanpa memanggil repository; tepat `3` dan `100` karakter diterima | Unit & Widget |
| S-03 | **Kasus Tepi (Aturan Bisnis)** | Duplikasi judul tugas aktif vs tugas yang sudah selesai | Tugas `"Belajar Unit Test"` sudah ada | Ditolak jika tugas lama masih aktif (case-insensitive); diizinkan jika tugas lama sudah ditandai selesai (`isCompleted: true`) | Unit |
| S-04 | **Kasus Kegagalan (Error)** | Sumber data (`TaskRepository`) melempar exception saat memuat/menyimpan | `FakeTaskRepository(loadError: Exception(...))` | Error tidak berubah diam-diam menjadi list kosong; UI menampilkan `MaterialBanner` error dan tombol **Coba Lagi** memulihkan daftar saat repository kembali normal | Unit & Widget |
| S-05 | **Kasus Asinkron UI** | Status pemuatan data awal (*loading state*) | `Completer` menahan respons `getTasks()` | `CircularProgressIndicator` tampil selama proses berlangsung dan hilang begitu data tiba (tanpa `Future.delayed`) | Widget |
| S-06 | **Alur Utama (End-to-End)** | Login → Beranda → Daftar Tugas Kampus → Validasi → Tambah → Tandai Selesai | Aplikasi penuh dijalankan pada emulator Android | Pengguna berhasil login, membuka halaman tugas, melihat validasi saat kosong, menambah `"Laporan Praktikum Minggu 12"`, dan mencentang tugas selesai | Integration |
