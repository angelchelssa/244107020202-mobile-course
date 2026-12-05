# Minggu 12: Testing & Quality Assurance

**Nama:** Angel Chelsea  
**NIM:** 244107020202  
**Repository:** `244107020202-mobile-course`  
**Fitur yang Diuji:** Daftar Tugas Kampus (`lib/features/tasks/`) pada project `campu_notify`  

## Daftar Isi
- [Praktikum 1: Skenario dan Unit Test](#praktikum-1-skenario-dan-unit-test)
- [Praktikum 2: Fake Repository dan Widget Test](#praktikum-2-fake-repository-dan-widget-test)
- [Praktikum 3: Integration Test](#praktikum-3-integration-test)
- [Praktikum 4: Hasil Test, Coverage, dan Temuan](#praktikum-4-hasil-test-coverage-dan-temuan)b8
- [Refleksi](#refleksi)

---

## Praktikum 1: Skenario dan Unit Test

Detail lengkap skenario ada di [docs/test-scenarios.md](docs/test-scenarios.md):

| ID | Kategori | Skenario | Hasil yang Diharapkan |
|----|----------|----------|-----------------------|
| S-01 | Sukses | Input `"   Susun Widget Test   "` | Spasi tepi dihapus, tersimpan ke repository, tampil di daftar, input bersih |
| S-02 | Kasus Tepi | Kosong/spasi, `< 3` karakter, `> 100` karakter | `< 3` & `> 100` ditolak tanpa memanggil repository; tepat `3` & `100` diterima |
| S-03 | Kasus Tepi | Judul duplikat aktif vs selesai | Ditolak (*case-insensitive*) bila masih aktif; diizinkan bila tugas lama selesai |
| S-04 | Kegagalan | `TaskRepository` melempar exception | Exception diteruskan (bukan list kosong); UI menampilkan banner error & tombol *Coba Lagi* |
| S-05 | Asinkron UI | Proses muat ditahan dengan `Completer` | `CircularProgressIndicator` tampil deterministik tanpa `Future.delayed` |
| S-06 | End-to-End | Login → Beranda → Daftar Tugas → Tambah & Selesai | Alur penuh berjalan berkesinambungan di `integration_test/app_test.dart` |

Unit test (`task_title_validator_test.dart` & `task_service_test.dart`) menggunakan `group` dan pola **Arrange–Act–Assert**.

---

## Praktikum 2: Fake Repository dan Widget Test

- **Kontrak & Fake:** `TaskRepository` dipisahkan dari UI dan diganti dengan `FakeTaskRepository` (`test/helpers/fake_task_repository.dart`) untuk menguji kasus sukses, loading (`Completer`), dan error secara deterministik.
- **Widget Test (`task_list_page_test.dart`):** menguji *empty state*, indikator loading, validasi form kosong/pendek, tambah-centang-hapus tugas, serta pemulihan error lewat tombol **Coba Lagi**.

<table border="1" cellpadding="8" cellspacing="0" align="center" width="750">
  <tr>
    <th align="center" width="50%">Empty State &amp; Validasi Input</th>
    <th align="center" width="50%">Tambah Tugas &amp; Tandai Selesai</th>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/04-tasks-validation.png" width="240" alt="Validasi input kosong"></td>
    <td align="center"><img src="screenshots/05-tasks-completed.png" width="240" alt="Tugas ditambah dan selesai"></td>
  </tr>
  <tr>
    <td align="center">Pesan error merah saat input kosong</td>
    <td align="center">Tugas berhasil ditambah dan dicentang selesai</td>
  </tr>
</table>

---

## Praktikum 3: Integration Test

File `integration_test/app_test.dart` menguji alur: Login → HomePage → Daftar Tugas Kampus → validasi kosong → tambah tugas → centang selesai.

```powershell
flutter test integration_test/app_test.dart -d android
```

**Kendala Perangkat:** Pengujian dikerjakan tanpa Android Emulator. Argumen `-d android` ditolak karena Flutter membutuhkan ID perangkat spesifik (`322f08db` untuk perangkat fisik Vivo `V2029`), bukan nama platform `'android'`. Kode `app_test.dart` telah terverifikasi bersih lewat `flutter analyze`.

<table border="1" cellpadding="8" cellspacing="0" align="center" width="750">
  <tr>
    <th align="center">Eksekusi Perintah Integration Test &amp; Pemeriksaan Perangkat</th>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/03-integration-test.png" width="680" alt="Perintah integration test"></td>
  </tr>
</table>

---

## Praktikum 4: Hasil Test, Coverage, dan Temuan

### 1. Hasil Analisis dan Pengujian

| Perintah | Hasil |
|----------|-------|
| `flutter analyze` | `No issues found!` |
| `flutter test` | `+73: All tests passed!` |
| `flutter test --coverage` | `+73: All tests passed!` (`coverage/lcov.info` terbentuk) |

<table border="1" cellpadding="8" cellspacing="0" align="center" width="750">
  <tr>
    <th align="center">Hasil flutter analyze dan flutter test</th>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/01-analyze-unit-widget-test.png" width="660" alt="Analyze dan test"></td>
  </tr>
</table>

<table border="1" cellpadding="8" cellspacing="0" align="center" width="750">
  <tr>
    <th align="center">Hasil flutter test --coverage</th>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/02-test-coverage.png" width="660" alt="Test coverage"></td>
  </tr>
</table>

### 2. Ringkasan Code Coverage (`lcov.info`)

| File / Bagian | Baris (`LH / LF`) | Coverage |
|---------------|-------------------|----------|
| `tasks/domain/services/task_service.dart` | `12 / 12` | **100,0%** |
| `tasks/presentation/pages/task_list_page.dart` | `70 / 71` | **98,6%** |
| `tasks/presentation/providers/task_providers.dart` | `42 / 46` | **91,3%** |
| `tasks/domain/services/task_title_validator.dart` | `15 / 17` | **88,2%** |
| `tasks/domain/entities/campus_task.dart` | `7 / 16` | **43,8%** |
| `tasks/data/repositories/in_memory_task_repository.dart` | `0 / 26` | **0,0%** |
| **Subtotal Domain + Presentation Fitur Tugas** | **`146 / 162`** | **`90,12%`** |
| **Total Keseluruhan Project (`lib/`)** | **`551 / 1.086`** | **`50,74%`** |

### 3. Temuan yang Belum Terselesaikan

- `InMemoryTaskRepository` tercatat `0%` pada unit/widget test karena disubtitusi oleh `FakeTaskRepository`.
- Cabang gagal pada `toggleTask` dan `deleteTask` di `TaskListNotifier` (4 baris) belum memiliki kasus uji widget tersendiri.
- `integration_test/app_test.dart` belum dieksekusi pada emulator aktif.

---

## Refleksi

1. **Bug yang mungkin terlewat tanpa pengujian:** *Silent error* (gagal baca data dianggap daftar kosong) serta duplikasi judul tugas dengan perbedaan spasi/huruf kapital atau saat tugas lama sudah selesai.
2. **Bagian yang perlu fake & manfaatnya:** `TaskRepository` diganti `FakeTaskRepository` agar pengujian tidak bergantung pada jaringan/waktu tunda nyata dan dapat memicu skenario loading maupun error secara konsisten.
3. **Perbedaan nilai widget test vs integration test:** Widget test menguji variasi state UI `TaskListPage` dengan sangat cepat secara terisolasi, sedangkan integration test memastikan seluruh alur lintas halaman (Login, GoRouter, hingga halaman tugas) benar-benar terhubung.
