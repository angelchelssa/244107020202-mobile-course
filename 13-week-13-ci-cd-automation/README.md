# Minggu 13: CI/CD dan Otomatisasi (GitHub Actions)

**Nama:** Angel Chelsea  
**NIM:** 244107020202  
**Repository:** `244107020202-mobile-course`  
**Project:** `campu_notify` (`13-week-13-ci-cd-automation/`, versi `1.1.0+2`)  

## Daftar Isi
- [Praktikum 1: Konfigurasi Workflow CI/CD Flutter](#praktikum-1-konfigurasi-workflow-cicd-flutter)
- [Praktikum 2: Build APK/AAB dan Artefak Rilis](#praktikum-2-build-apkaab-dan-artefak-rilis)
- [Praktikum 3: Versioning, Secrets, dan Risiko Keamanan](#praktikum-3-versioning-secrets-dan-risiko-keamanan)
- [Praktikum 4: Bukti Eksekusi Pipeline & Commit](#praktikum-4-bukti-eksekusi-pipeline--commit)
- [Refleksi](#refleksi)

---

## Praktikum 1: Konfigurasi Workflow CI/CD Flutter

Workflow didefinisikan di [`.github/workflows/flutter-ci.yml`](../.github/workflows/flutter-ci.yml) dengan hak akses minimum (`permissions: contents: read`) dan `concurrency` agar run lama pada branch yang sama otomatis dibatalkan.

| Urutan | Pemeriksaan / Step | Perintah / Action | Tujuan |
|--------|--------------------|-------------------|--------|
| 1 | Checkout & Setup | `actions/checkout@v4`, `setup-java@v4` (JDK 21), `flutter-action@v2` (`stable`) | Menyiapkan lingkungan build konsisten di `ubuntu-latest` |
| 2 | Dependencies | `flutter pub get` | Memastikan paket sesuai `pubspec.lock` |
| 3 | Format Check | `dart format --output=none --set-exit-if-changed .` | Menolak kode yang belum diformat standar |
| 4 | Static Analysis | `flutter analyze --fatal-infos` | Menggagalkan build bila ada `error`, `warning`, maupun `info` |
| 5 | Automated Tests | `flutter test --coverage` | Menjalankan seluruh 73 unit & widget test |

---

## Praktikum 2: Build APK/AAB dan Artefak Rilis

Setelah seluruh pemeriksaan dan pengujian lulus, pipeline membangun paket rilis Android dan menyimpannya dengan retensi 7 hari (`if-no-files-found: error`):
- `flutter build apk --release` → `build/app/outputs/flutter-apk/app-release.apk` (uji internal).
- `flutter build appbundle --release` → `build/app/outputs/bundle/release/app-release.aab` (distribusi Google Play).
- `actions/upload-artifact@v4` → mengunggah artefak **`android-builds`** (`75.5 MB`).

---

## Praktikum 3: Versioning, Secrets, dan Risiko Keamanan

Rincian lengkap tersedia di [docs/ci-security-versioning.md](docs/ci-security-versioning.md):

- **Versi Saat Ini (`pubspec.yaml`):** `1.1.0+2` (naik dari `1.0.0+1`).
- **Versi Berikutnya:** `1.1.1+3` (jika perbaikan bug/*patch*) atau `1.2.0+3` (jika penambahan fitur baru), ditandai dengan tag Git (mis. `v1.1.0`) setelah lulus seluruh pemeriksaan CI di `main`.
- **Risiko Keamanan yang Masih Perlu Ditangani:**
  1. **Release Signing masih memakai Debug Key:** `buildTypes.release` masih memakai `signingConfigs.getByName("debug")`; untuk rilis produksi, upload keystore dan password harus disimpan di **GitHub Actions Secrets** khusus workflow rilis yang dibatasi (bukan workflow PR).
  2. **Konfigurasi `google-services.json`:** Diabaikan di `.gitignore` dan hanya direstore lewat `secrets.GOOGLE_SERVICES_JSON` bila tersedia (PR dari fork tidak mendapat akses secret).
  3. **API Key Gemini & `--dart-define`:** Kunci AI tidak dimasukkan ke `--dart-define` (karena dapat diekstrak dari APK/AAB), melainkan disimpan di `FlutterSecureStorage` perangkat atau dipindahkan ke backend proxy untuk produksi.

---

## Praktikum 4: Bukti Eksekusi Pipeline & Commit

- **Commit penghasil artefak:** `3bde0ce` (`build(week-13): bump Android Gradle Plugin to 9.1.1 for Flutter CI`)
- **Workflow Run:** `Flutter CI #6` pada Pull Request `#6` (`week-13-ci-cd`), status **Success** (`6m 43s`)
- **Artefak:** `android-builds` (`75.5 MB`)

<table border="1" cellpadding="8" cellspacing="0" align="center" width="750">
  <tr>
    <th align="center">1. Pemeriksaan Lokal (Format, Analyze --fatal-infos, Test --coverage)</th>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/01-local-ci-checks.png" width="680" alt="Pemeriksaan lokal CI"></td>
  </tr>
</table>

<table border="1" cellpadding="8" cellspacing="0" align="center" width="750">
  <tr>
    <th align="center">2. Status Workflow Flutter CI #6 di GitHub Actions (Success — 6m 43s)</th>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/02-github-actions-steps.png" width="680" alt="Status Flutter CI hijau"></td>
  </tr>
</table>

<table border="1" cellpadding="8" cellspacing="0" align="center" width="750">
  <tr>
    <th align="center">3. Artefak android-builds (APK &amp; AAB — 75.5 MB)</th>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/03-github-artifacts.png" width="680" alt="Artefak android-builds"></td>
  </tr>
</table>

---

## Refleksi

1. **Masalah yang ditemukan otomatis sebelum merge:**
   - Pada run awal, `flutter analyze --fatal-infos` langsung mendeteksi 17 peringatan `deprecated_member_use` untuk `package:flutter/material.dart` di SDK Flutter terbaru pada runner CI.
   - Saat tahap build APK, pipeline juga mendeteksi ketidakcocokan versi Android Gradle Plugin (`9.1.0` vs minimum `9.1.1` yang disyaratkan Flutter `stable` di runner), sehingga diperbaiki sebelum merge.
2. **Informasi yang dibutuhkan untuk menyelidiki build yang gagal:**
   - Nama step yang gagal pada halaman job (`test-and-build`), pesan error spesifik pada log (mis. kode status HTTP `429` dari Maven Central atau nomor baris `analysis_options`/Gradle), serta hash commit dan versi Flutter/Gradle yang digunakan runner.
3. **Bagian yang masih perlu persetujuan atau pemeriksaan manual sebelum rilis:**
   - Peninjauan konfigurasi *release signing* (upload keystore produksi), izin aplikasi pada `AndroidManifest.xml`, pengujian langsung APK/AAB pada perangkat fisik, serta persetujuan rilis ke Google Play Console.
