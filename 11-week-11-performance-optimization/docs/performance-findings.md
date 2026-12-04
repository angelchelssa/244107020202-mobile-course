# Temuan Profiling Baseline (Minggu 11)

Diambil menggunakan **Flutter DevTools** dalam mode `--profile` (`flutter run --profile`) pada emulator Android `sdk gphone64 x86_64` (Impeller OpenGLES) di halaman **Daftar Pengumuman (Baseline)** (`/pengumuman-baseline`).

Skenario uji: membuka halaman daftar pengumuman, menunggu gambar awal dimuat, melakukan scroll cepat naik-turun, membuka halaman detail pengumuman, lalu kembali ke daftar.

---

## 1. Daftar Masalah yang Ditemukan

| # | Masalah Performa | Bukti pada Flutter DevTools | Lokasi Kode | Bukti Screenshot |
|---|------------------|-----------------------------|-------------|------------------|
| 1 | **Tidak ada Lazy Loading (`ListView(children)`)** — seluruh 200 widget item langsung dibangun sekaligus saat halaman dibuka | Tab **Performance** (Frame #220): *UI Jank Detected* dengan fase **Build 30,6 ms** dan **Layout 4,7 ms** (> budget 16,67 ms) | `announcement_list_baseline_page.dart` (`ListView(children: _items.map(...))`) | `screenshots/before-profile.png` |
| 2 | **Gambar resolusi penuh (`1600x1000`) tanpa resize decode & tanpa cache disk** untuk thumbnail ukuran `72x72` px | Tab **Performance** (Frame #220): *Raster Jank Detected* dengan waktu **Raster 39,1 ms** | `announcement_list_baseline_page.dart` (`Image.network(a.imageUrl)`) | `screenshots/before-profile.png` |
| 3 | **Widget Rebuild Berlebih di Root** — `Timer.periodic` 1 detik memanggil `setState` pada halaman utama sehingga seluruh 200 item dibangun ulang tiap detik tanpa `const` | Tab **Performance**: deretan batang merah (*Jank / slow frame*) berulang sepanjang sesi (33 jank frames, rata-rata 41 FPS) | `announcement_list_baseline_page.dart` (`Timer.periodic` + ketiadaan `const`) | `screenshots/before-profile.png` |
| 4 | **Fetch seluruh data sekaligus tanpa Pagination & tanpa Cache** | Tab **Memory** (*Profile Memory*): class `Announcement` langsung mengalokasikan **200 instances (6,3 KB)** sekaligus di memori | `announcement_remote_datasource.dart` (`fetchAll()`) | `screenshots/before-memory.png` |

---

## 2. Ringkasan Metrik Baseline

| Metrik | Nilai Baseline | Batas Ideal (60 FPS) | Status |
|--------|----------------|----------------------|--------|
| Frame Build Time (Frame #220 - UI) | **30,6 ms** (+ Layout **4,7 ms**) | < 16,67 ms | Melebihi budget (*UI Jank*) |
| Frame Raster Time (Frame #220 - GPU) | **39,1 ms** | < 16,67 ms | Melebihi budget (*Raster Jank*) |
| Jumlah Jank Frames (sesi rekam) | **33 frames** (rata-rata **41 FPS**) | 0 jank (60 FPS) | Patah-patah saat scroll |
| Memori Aplikasi (RSS / Allocated) | **221,42 MB** RSS / **15,76 MB** Allocated | Stabil & minimal | Overhead gambar penuh |
| Total Dart Heap Size | **13,3 MB** (Heap **13,1 MB**) | Minimal sesuai viewport | Memuat semua objek di awal |
| Jumlah Instance `Announcement` | **200 instances** (`6,3 KB`) | Sesuai halaman aktif (20) | Tidak ada pagination |
