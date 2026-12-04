# Minggu 11: Optimasi Performa Aplikasi Flutter

**Nama:** Angel Chelsea  
**NIM:** 244107020202  
**Repository:** `244107020202-mobile-course`  
**Project:** `campu_notify` — Optimasi Fitur Daftar Pengumuman Kampus  

## Daftar Isi
- [Praktikum 1: Baseline Profiling dan Identifikasi Bottleneck](#praktikum-1-baseline-profiling-dan-identifikasi-bottleneck)
- [Praktikum 2: Penerapan Teknik Optimasi](#praktikum-2-penerapan-teknik-optimasi)
- [Praktikum 3: Verifikasi Profiling (Before vs After) dan Memory Leak](#praktikum-3-verifikasi-profiling-before-vs-after-dan-memory-leak)
- [Praktikum 4: Pemeriksaan Kode dan Unit Test](#praktikum-4-pemeriksaan-kode-dan-unit-test)
- [Refleksi](#refleksi)

---

## Praktikum 1: Baseline Profiling dan Identifikasi Bottleneck

Pengukuran dilakukan menggunakan **Flutter DevTools** dalam mode `--profile` (`flutter run --profile`) pada emulator Android `sdk gphone64 x86_64` (Impeller OpenGLES). Dua rute disediakan berdampingan pada aplikasi agar perbandingan adil pada perangkat yang sama:
- **Baseline (`/pengumuman-baseline`):** sengaja memuat seluruh 200 item sekaligus tanpa optimasi.
- **Teroptimasi (`/pengumuman-list`):** menerapkan lazy loading, pagination, image resize/cache, isolasi rebuild, dan repository cache.

<table border="1" cellpadding="8" cellspacing="0" align="center" width="750">
  <tr>
    <th align="center" width="50%">Tampilan Baseline</th>
    <th align="center" width="50%">Tampilan Teroptimasi</th>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/before-app.png" width="240" alt="Halaman Baseline"></td>
    <td align="center"><img src="screenshots/after-app.png" width="240" alt="Halaman Teroptimasi"></td>
  </tr>
  <tr>
    <td align="center">Memuat 200 item sekaligus + timer rebuild tiap detik</td>
    <td align="center">Memuat 20 item per halaman + lazy builder &amp; cache</td>
  </tr>
</table>

### Temuan Masalah pada Baseline

Dokumentasi lengkap tersedia di [docs/performance-findings.md](docs/performance-findings.md):

| # | Bottleneck | Bukti pada DevTools | Dampak |
|---|------------|---------------------|--------|
| 1 | `ListView(children)` tanpa lazy builder | Frame #220: **Build 30,6 ms**, **Layout 4,7 ms** (*UI Jank*) | Seluruh 200 kartu dibangun sekaligus di frame awal |
| 2 | `Image.network` resolusi penuh `1600x1000` untuk kotak `72x72` px | Frame #220: **Raster 39,1 ms** (*Raster Jank*) | Beban decode gambar tinggi di GPU dan tanpa cache disk |
| 3 | `Timer.periodic` 1 detik memanggil `setState` di root tanpa `const` | **33 jank frames**, rata-rata turun ke **41 FPS** | Seluruh pohon widget dibangun ulang tiap detik |
| 4 | `fetchAll()` tanpa pagination & tanpa cache | `Announcement` langsung membuat **200 instances (6,3 KB)** | Boros memori awal dan memanggil jaringan berulang tiap buka halaman |

---

## Praktikum 2: Penerapan Teknik Optimasi

Detail teknis dan alasan pemilihan didokumentasikan di [docs/performance-report.md](docs/performance-report.md):

| # | Teknik | File | Ringkasan Implementasi |
|---|--------|------|------------------------|
| 1 | **Lazy Loading + `itemExtent`** | `announcement_list_page.dart` | `ListView.builder` dengan `itemExtent: 96` agar hanya membangun item di viewport dengan kalkulasi layout tetap |
| 2 | **Pagination (Infinite Scroll)** | `announcement_providers.dart` | Memuat bertahap 20 item per halaman saat posisi scroll mendekati `maxScrollExtent - 200` dengan guard anti-duplikasi |
| 3 | **Optimasi Gambar (`CachedNetworkImage`)** | `announcement_tile.dart` | Mengambil thumbnail `300x200`, membatasi decode memori `memCacheWidth: 150` & `memCacheHeight: 150`, serta menyimpan ke cache disk |
| 4 | **Ekstraksi Widget + `const` + `RepaintBoundary`** | `announcement_tile.dart` | Memisahkan `AnnouncementTile` (`const` constructor) yang dibungkus `RepaintBoundary` agar area *paint* terisolasi |
| 5 | **Riverpod `select`** | `announcement_list_page.dart` | `ref.watch(announcementListProvider.select(...))` agar perubahan properti internal tidak memicu rebuild berlebih |
| 6 | **Repository Cache (*Stale-While-Revalidate*)** | `announcement_repository.dart` | Cache per halaman (TTL 2 menit), menampilkan data *stale* instan saat *pull-to-refresh*, serta fallback ke cache saat offline |
| 7 | **Proper `dispose()`** | `announcement_list_page.dart` | Melepas listener dan memanggil `_scrollController.dispose()` untuk mencegah *memory leak* |

---

## Praktikum 3: Verifikasi Profiling (Before vs After) dan Memory Leak

### 1. Perbandingan CPU / Frame Time (Tab Performance)

<table border="1" cellpadding="8" cellspacing="0" align="center" width="750">
  <tr>
    <th align="center">Before — Baseline (Build 30,6 ms, Layout 4,7 ms, Raster 39,1 ms)</th>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/before-profile.png" width="700" alt="Performance Before"></td>
  </tr>
</table>

<table border="1" cellpadding="8" cellspacing="0" align="center" width="750">
  <tr>
    <th align="center">After — Teroptimasi (Build &amp; Layout &lt; 2 ms, Paint 9,4 ms, Raster &lt; 0,1 ms)</th>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/after-profile.png" width="700" alt="Performance After"></td>
  </tr>
</table>

### 2. Perbandingan Memori & Jumlah Instance (Tab Memory)

<table border="1" cellpadding="8" cellspacing="0" align="center" width="750">
  <tr>
    <th align="center">Before — Dart Size 13,3 MB | Announcement: 200 instances</th>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/before-memory.png" width="700" alt="Memory Before"></td>
  </tr>
</table>

<table border="1" cellpadding="8" cellspacing="0" align="center" width="750">
  <tr>
    <th align="center">After — Dart Size 12,1 MB | Announcement: 32 instances | CachedNetworkImage: 12 instances</th>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/after-memory.png" width="700" alt="Memory After"></td>
  </tr>
</table>

### 3. Ringkasan Metrik Before vs After

| Metrik | Before (Baseline) | After (Teroptimasi) | Hasil |
|--------|-------------------|---------------------|-------|
| **UI Build + Layout** | **30,6 ms + 4,7 ms** | **< 2 ms** (Paint 9,4 ms) | Masuk ke dalam budget < 16,67 ms |
| **Raster Thread** | **39,1 ms** | **< 0,1 ms** | Turun **>99%** setelah resize decode & `RepaintBoundary` |
| **Total Dart Size** | **13,3 MB** | **12,1 MB** | Lebih hemat **1,2 MB** di Dart Heap |
| **Instance `Announcement`** | **200 instances** (`6,3 KB`) | **32 instances** (`1,0 KB`) | Turun **84%** berkat pagination |
| **Widget Gambar Aktif** | 200 `Image.network` | **12 `CachedNetworkImage`** | Hanya membangun item yang terlihat di viewport |

### 4. Pemeriksaan Memory Leak (Heap Snapshot)

Dilakukan navigasi halaman daftar ↔ detail berulang **5 kali**, lalu diperiksa pada **Diff Snapshots**:
- Grafik memori mendatar stabil (Dart Heap `17,2 MB`, Reachable `14,6 MB`).
- `ConsumerStatefulElement` tetap **3 instances (`0,3 KB`)** tanpa penumpukan halaman lama, dan cache gambar tertahan wajar di `ImageCache` (`20` instances `MultiImageStreamCompleter`).

<table border="1" cellpadding="8" cellspacing="0" align="center" width="750">
  <tr>
    <th align="center">Heap Snapshot setelah navigasi bolak-balik 5x</th>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/memory-snapshot.png" width="700" alt="Memory Snapshot"></td>
  </tr>
</table>

---

## Praktikum 4: Pemeriksaan Kode dan Unit Test

Dijalankan dari folder `11-week-11-performance-optimization`:

| Perintah | Fungsi | Hasil |
|----------|--------|-------|
| `flutter analyze` | Analisis statis kode | No issues found! |
| `flutter test` | Seluruh unit & widget test (termasuk 9 test baru cache & pagination) | +55: All tests passed! |

<table border="1" cellpadding="8" cellspacing="0" align="center" width="750">
  <tr>
    <th align="center">Hasil flutter analyze dan flutter test</th>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/analyze-test.png" width="650" alt="Hasil flutter analyze dan flutter test"></td>
  </tr>
</table>

---

## Refleksi

1. **Optimasi dengan dampak terbesar dan alasannya:** Kombinasi **optimasi gambar (`CachedNetworkImage` + `memCacheWidth/Height: 150` + thumbnail)** serta **`ListView.builder` dengan pagination**. Pada baseline, decoding gambar `1600x1000` memakan waktu Raster **39,1 ms** dan membangun 200 item sekaligus memakan Build **30,6 ms**; setelah dioptimasi, waktu Raster turun ke **< 0,1 ms** dan jumlah objek `Announcement` di memori turun dari **200** menjadi **32**.
2. **Cara memverifikasi optimasi benar-benar bekerja (bukan placebo):** Mengukur kedua halaman pada build `--profile` yang sama menggunakan Flutter DevTools, lalu membandingkan angka kuantitatif pada *Frame Analysis* (durasi Build, Layout, Raster dalam milidetik) dan tabel *Profile Memory* (jumlah aktual instance `Announcement` dan `CachedNetworkImage` di heap), ditambah unit test otomatis untuk memastikan cache benar-benar menekan jumlah panggilan datasource (`expect(remote.calls, 1)`).
3. **Trade-off yang dihadapi:** Kode menjadi lebih kompleks dibanding sekadar `fetchAll()` + `ListView(children)` — perlu state manajemen halaman (`page`, `hasMore`, `isLoading`), `ScrollController` beserta `dispose()`, aturan TTL cache di repository, serta batasan tinggi tetap (`itemExtent: 96`) yang membuat tinggi kartu kurang fleksibel jika panjang teks bervariasi.
4. **Kapan optimasi *premature* sebaiknya dihindari:** Saat jumlah data pasti sedikit dan statis (misalnya menu pengaturan berisi 5 item), atau sebelum ada bukti bottleneck dari hasil profiling nyata di mode `--profile`, karena menambah cache, `RepaintBoundary`, dan pagination di semua tempat justru memperumit kode dan meningkatkan risiko bug state stale tanpa manfaat yang terasa bagi pengguna.

### Checklist Verifikasi Mandiri

- [x] Minimal 3 teknik optimasi diterapkan (7 teknik diimplementasikan)
- [x] Baseline metrics, temuan, dan hasil verifikasi terdokumentasi di [docs/performance-findings.md](docs/performance-findings.md) dan [docs/performance-report.md](docs/performance-report.md)
- [x] `flutter analyze` bersih dan `flutter test` hijau (+55 passed)
- [x] Bukti screenshot tersimpan di folder `screenshots/`
