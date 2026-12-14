# Catatan Versioning, Secrets, dan Keamanan Pipeline CI/CD (Minggu 13)

## 1. Skema Semantic Versioning (`pubspec.yaml`)

- **Versi sebelumnya (Minggu 12):** `1.0.0+1`
- **Versi saat ini (Minggu 13):** `1.1.0+2`
  - `1.1.0` (*MINOR* naik): penambahan fitur baru yang kompatibel ke belakang (Daftar Tugas Kampus & pipeline rilis otomatis).
  - `+2` (*build number* naik): setiap artefak baru yang dibangun untuk distribusi wajib memiliki `versionCode` lebih tinggi.
- **Rencana versi berikutnya:**
  - `1.1.1+3` jika rilis berikutnya hanya berisi perbaikan bug/patch kecil.
  - `1.2.0+3` jika rilis berikutnya menambahkan fitur kompatibel baru (misalnya sinkronisasi tugas ke cloud).
  - Tag Git yang direkomendasikan setelah commit lolos seluruh pemeriksaan CI di `main`: `v1.1.0`.

---

## 2. Pemeriksaan Otomatis di Pipeline (`.github/workflows/flutter-ci.yml`)

| Urutan | Langkah | Perintah / Action | Tujuan |
|--------|---------|-------------------|--------|
| 1 | Checkout | `actions/checkout@v4` | Mengambil kode sumber dengan izin minimum (`contents: read`) |
| 2 | Setup JDK & Flutter | `setup-java@v4` (JDK 21) + `flutter-action@v2` (`3.47.6`) | Menjamin lingkungan kompilasi Gradle 9.3.1 & Flutter identik dengan lokal |
| 3 | Dependencies | `flutter pub get` | Mengunduh paket sesuai `pubspec.lock` |
| 4 | Format Check | `dart format --output=none --set-exit-if-changed .` | Menggagalkan pipeline bila ada file Dart yang belum diformat standar |
| 5 | Static Analysis | `flutter analyze --fatal-infos` | Menggagalkan pipeline bahkan pada temuan level `info`, `warning`, maupun `error` |
| 6 | Automated Tests | `flutter test --coverage` | Menjalankan seluruh 73 unit & widget test dan memastikan regresi tertangkap |
| 7 | Release Build | `flutter build apk --release` & `flutter build appbundle --release` | Membangun paket instalasi uji internal (`.apk`) dan distribusi Play Store (`.aab`) |
| 8 | Upload Artifact | `actions/upload-artifact@v4` (`android-builds`, retensi 7 hari) | Menyimpan APK & AAB agar dapat diunduh dan ditinjau tanpa rebuild manual |

---

## 3. Batasan Rahasia (Secrets) & Risiko Keamanan yang Masih Perlu Ditangani

1. **Release Signing masih memakai Debug Key (`build.gradle.kts`):**
   - Saat ini `buildTypes.release` masih menggunakan `signingConfigs.getByName("debug")` agar pipeline CI akademik dapat menghasilkan APK/AAB tanpa mengekspos keystore produksi pada workflow `pull_request`.
   - Sebelum publikasi ke Google Play Store, wajib membuat *upload keystore* khusus dan menyimpannya di **GitHub Actions Secrets** (base64 keystore + password) hanya pada workflow rilis bertag/terproteksi, bukan pada workflow PR.
2. **File `google-services.json`:**
   - Diabaikan lewat `.gitignore` agar konfigurasi Firebase lokal tidak bocor di riwayat Git publik. Gradle hanya menerapkan plugin `com.google.gms.google-services` apabila file tersedia melalui GitHub Secret `GOOGLE_SERVICES_JSON`.
3. **API Key Gemini & `--dart-define`:**
   - Kunci Gemini tidak pernah dimasukkan ke `--dart-define` ataupun kode sumber karena nilai `--dart-define` tertanam di dalam binary klien dan dapat diekstrak melalui *reverse engineering* APK/AAB. Kunci tetap diinput pengguna pada `FlutterSecureStorage` perangkat (atau melalui backend proxy untuk produksi penuh).
4. **Izin Workflow & Pull Request dari Fork:**
   - Workflow dibatasi `permissions: contents: read` (prinsip *least privilege*) dan PR dari fork eksternal secara default tidak memperoleh akses ke GitHub Secrets.
