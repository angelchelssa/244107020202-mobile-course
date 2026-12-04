# Laporan Optimasi Performa (Minggu 11)

**Project:** `campu_notify` — Fitur Daftar Pengumuman Kampus  
**Lingkungan Profiling:** Android Emulator `sdk gphone64 x86_64` (64-bit, Impeller OpenGLES), mode `--profile` (`flutter run --profile`)  

Perbandingan dilakukan pada build `--profile` yang sama antara dua rute:
- **Baseline (`/pengumuman-baseline`):** `announcement_list_baseline_page.dart`
- **Teroptimasi (`/pengumuman-list`):** `announcement_list_page.dart`

---

## 1. Baseline Metrics

Detail temuan awal terdokumentasi di [performance-findings.md](performance-findings.md):
- **UI Phase (Frame #220):** `Build 30,6 ms` + `Layout 4,7 ms` (*UI Jank Detected*).
- **Raster Phase (Frame #220):** `Raster 39,1 ms` (*Raster Jank Detected*).
- **Frame Rate & Jank:** `33` jank frames, rata-rata `41 FPS`.
- **Memori:** RSS `221,42 MB`, Total Dart Size `13,3 MB` (`13,1 MB` Dart Heap), dengan **`200` instances** `Announcement` langsung hidup di memori sekaligus.

Bukti baseline:
- `screenshots/before-profile.png`
- `screenshots/before-memory.png`

---

## 2. Optimasi yang Diterapkan dan Alasan Pemilihan

| # | Teknik Optimasi | Implementasi pada Kode | Alasan Pemilihan |
|---|-----------------|------------------------|------------------|
| 1 | **Lazy Loading (`ListView.builder` + `itemExtent: 96`)** | `AnnouncementListPage` hanya membangun item yang terlihat di layar dan memberi tinggi tetap `96` px | Menghilangkan biaya *Build* dan *Layout* 200 item sekaligus; tinggi tetap membuat kalkulasi scroll `O(1)` tanpa mengukur tiap anak |
| 2 | **Pagination (Infinite Scroll)** | `AnnouncementListNotifier.loadNext()` memuat 20 item per halaman saat scroll mendekati `maxScrollExtent - 200` | Menurunkan payload awal dan jumlah objek `Announcement` di memori hingga 84% pada pemuatan awal |
| 3 | **Optimasi Gambar (`CachedNetworkImage` + Resize Decode)** | Menggunakan URL thumbnail `300x200` + `memCacheWidth: 150`, `memCacheHeight: 150`, dan cache disk | Mengatasi bottleneck terbesar pada Raster Thread (`39,1 ms` -> `< 0,1 ms`) karena GPU tidak lagi men-decode gambar `1600x1000` |
| 4 | **Ekstraksi Widget + `const` + `RepaintBoundary`** | Memecah item menjadi `AnnouncementTile` dengan constructor `const` dan membungkusnya dalam `RepaintBoundary` | Mengisolasi area *paint* tiap kartu saat scroll dan mencegah rebuild widget statis (`_LoadingView`, placeholder, ikon) |
| 5 | **Riverpod `select` & Penghapusan Rebuild Periodik** | `ref.watch(announcementListProvider.select((s) => s.items.length))` dan menghapus `Timer.periodic` di root | Mencegah rebuild seluruh pohon widget ketika properti state lain (mis. `isLoading` internal) berubah |
| 6 | **Repository Cache (*Stale-While-Revalidate*)** | `AnnouncementRepository` menyimpan cache per halaman (TTL 2 menit), menyajikan data *stale* instan saat *pull-to-refresh*, serta fallback ke cache jika jaringan gagal | Mengurangi request berulang ke jaringan dan menjaga daftar tetap tampil walaupun koneksi terputus |
| 7 | **Pencegahan Memory Leak (`dispose`)** | Melepas listener dan memanggil `_scrollController.dispose()` pada `AnnouncementListPage.dispose()` | Mencegah objek `ScrollController` dan closure listener tertinggal di heap saat pengguna keluar-masuk halaman |

---

## 3. Hasil Verifikasi (Before vs After)

| Metrik | Baseline (Before) | Teroptimasi (After) | Perubahan & Analisis |
|--------|-------------------|---------------------|----------------------|
| **UI Phase (sampel frame)** | Build **30,6 ms**, Layout **4,7 ms** (Frame #220) | Build & Layout **< 2 ms**, Paint **9,4 ms** (Frame #428) | Beban Build + Layout turun drastis karena lazy builder & `itemExtent` |
| **Raster Phase (sampel frame)** | **39,1 ms** | **< 0,1 ms** | Turun **>99%** berkat `memCacheWidth/Height: 150`, thumbnail kecil, dan `RepaintBoundary` |
| **Total Dart Size (Memory)** | **13,3 MB** (Heap 13,1 MB) | **12,1 MB** (Heap 12,1 MB) | Turun **1,2 MB** (~9% lebih hemat di Dart Heap) |
| **Instance `Announcement` di Heap** | **200 instances** (`6,3 KB`) | **32 instances** (`1,0 KB`) | Turun **84%** (hanya halaman yang sudah di-scroll yang dimuat) |
| **Widget Item Aktif di Viewport** | 200 item dibangun sekaligus | **12 instances** `CachedNetworkImage` (`1,5 KB`) | Hanya item yang tampak di layar yang hidup di widget tree |
| **Catatan Jank pada Emulator** | 33 jank (41 FPS avg) | Akumulasi sesi 63 (30 frame tambahan saat *cold download* gambar & refresh di emulator x86_64) | Pada emulator software/OpenGLES, unduhan + penulisan disk cache gambar pertama kali tetap memicu lonjakan IO singkat, namun setelah ter-cache fase Raster stabil `< 0,1 ms` |

Bukti verifikasi:
- `screenshots/after-profile.png`
- `screenshots/after-memory.png`

---

## 4. Memory Profiling & Deteksi Leak

**Prosedur uji:**
1. Membuka halaman **Daftar Pengumuman (Teroptimasi)**.
2. Melakukan navigasi ke halaman detail (`/pengumuman/:id`) lalu kembali (Back) berulang **5 kali**.
3. Mengambil Heap Snapshot pada tab **Memory → Diff Snapshots** (`screenshots/memory-snapshot.png`).

**Hasil pengamatan:**
- Total Dart Heap berada pada **17,2 MB** dengan objek *Reachable* **14,6 MB** (grafik garis memori datar/stabil sepanjang waktu `01:01:51` – `01:02:52` tanpa tren menanjak).
- `ConsumerStatefulElement` yang aktif hanya **3 instances (`0,3 KB`)**, tidak bertambah menjadi 8+ setelah 5x buka-tutup halaman.
- `MultiImageStreamCompleter` tertahan stabil sebanyak **20 instances (`2,5 KB` shallow / `18,5 KB` retained)** di dalam `ImageCache` bawaan Flutter (`WidgetsFlutterBinding -> ImageCache`), bukan kebocoran referensi liar.
- Kesimpulan: `ScrollController` dan listener ter-dispose dengan benar, tidak ditemukan *memory leak*.

---

## 5. Verifikasi Unit Test

Seluruh aturan bisnis optimasi (cache hit dalam TTL, re-fetch setelah TTL kedaluwarsa, `forceRefresh`, fallback cache saat offline, serta guard *duplicate load* pada pagination) diuji otomatis melalui 9 unit test baru di `test/features/announcement/` (`flutter test` -> **+55: All tests passed!**).
