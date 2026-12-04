# Minggu 10: Integrasi Fitur AI

**Nama:** Angel Chelsea  
**NIM:** 244107020202  
**Repository:** `244107020202-mobile-course`  
**Fitur AI:** Chat asisten kampus (Google Gemini `gemini-4-hydrogen`) pada project `campu_notify`  

## Daftar Isi
- [Praktikum 1: Arsitektur dan Keamanan Fitur Chat AI](#praktikum-1-arsitektur-dan-keamanan-fitur-chat-ai)
- [Praktikum 2: Pengujian Aplikasi di Emulator](#praktikum-2-pengujian-aplikasi-di-emulator)
- [Praktikum 3: Bukti Mesin Hijau](#praktikum-3-bukti-mesin-hijau)
- [Tabel Risiko dan Mitigasi](#tabel-risiko-dan-mitigasi)
- [Refleksi](#refleksi)

---

## Praktikum 1: Arsitektur dan Keamanan Fitur Chat AI

### 1. Fitur yang Dibuat

- Halaman **Campus AI Assistant** dengan riwayat percakapan, indikator loading, dan tombol hapus riwayat.
- Halaman **Pengaturan Gemini API** untuk menyimpan, melihat (4 karakter terakhir), dan menghapus API key.
- Sanitasi input: pesan berisi NIK 16 digit atau nomor telepon ditolak sebelum dikirim.
- Batas **20 pesan per hari** dan riwayat dibatasi **12 pesan terakhir** per request.
- Pesan error ramah untuk timeout, offline, 400, 401/403, 429, 5xx, serta respons kosong atau terblokir.

### 2. Arsitektur (`lib/features/ai_chat/`)

```
presentation  (pages, widgets, Riverpod notifier/providers)
      |
   domain     (entities, repository interface, usecases, InputSanitizer)
      ^
    data      (GeminiRemoteDataSource, GeminiDioClient, ApiKeyStore,
               DailyUsageStore, repository impl)
```

Dependency rule Minggu 7 dipertahankan: layer domain tidak bergantung pada Flutter atau Dio.

### 3. Keamanan dan Prompt

- API key disimpan di `flutter_secure_storage` (`ApiKeyStore`) dan tidak ada di source code.
- System prompt: Bahasa Indonesia, maksimal 3 kalimat, tidak meminta atau mengulang data pribadi, tidak mengarang data kampus.
- Konstanta model: `kGeminiModel = 'gemini-4-hydrogen'` di `ai_chat_constants.dart`.
- Prompt, jawaban awal, dan keputusan verifikasi ada di [docs/ai-log.md](docs/ai-log.md).

---

## Praktikum 2: Pengujian Aplikasi di Emulator

### 1. API Key dan Chat Berhasil

<table border="1" cellpadding="8" cellspacing="0" align="center" width="750">
  <tr>
    <th align="center" width="33%">API key belum diatur</th>
    <th align="center" width="33%">Pengaturan API key</th>
    <th align="center" width="33%">Chat berhasil</th>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/01-api-key-kosong.png" width="230" alt="API key kosong"></td>
    <td align="center"><img src="screenshots/02-pengaturan-api-key.png" width="230" alt="Pengaturan API key"></td>
    <td align="center"><img src="screenshots/03-chat-berhasil.png" width="230" alt="Chat berhasil"></td>
  </tr>
  <tr>
    <td align="center">Banner peringatan dan snackbar saat key belum ada</td>
    <td align="center">Key tersimpan, hanya 4 karakter terakhir tampil</td>
    <td align="center">Jawaban Gemini dalam Bahasa Indonesia</td>
  </tr>
</table>

### 2. Privasi dan Fallback

<table border="1" cellpadding="8" cellspacing="0" align="center" width="750">
  <tr>
    <th align="center" width="33%">Penolakan NIK</th>
    <th align="center" width="33%">Penolakan nomor telepon</th>
    <th align="center" width="33%">Error jaringan</th>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/04-tolak-nik.png" width="230" alt="Tolak NIK"></td>
    <td align="center"><img src="screenshots/05-tolak-telepon.png" width="230" alt="Tolak telepon"></td>
    <td align="center"><img src="screenshots/06-error-api.png" width="230" alt="Error jaringan"></td>
  </tr>
  <tr>
    <td align="center">Input 16 digit ditolak sebelum dikirim</td>
    <td align="center">Input <code>08123456789</code> ditolak</td>
    <td align="center">Pesan ramah saat emulator offline</td>
  </tr>
</table>

---

## Praktikum 3: Bukti Mesin Hijau

Dijalankan dari folder `10-week-10-ai-feature-integration`:

| Perintah | Fungsi | Hasil |
|----------|--------|-------|
| `flutter analyze` | Analisis statis kode | No issues found! |
| `flutter test` | Jalankan seluruh test | +46: All tests passed! |

<table border="1" cellpadding="8" cellspacing="0" align="center" width="750">
  <tr>
    <th align="center">Hasil flutter analyze dan flutter test</th>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/analyze-test.png" width="650" alt="Hasil flutter analyze dan flutter test"></td>
  </tr>
</table>

---

## Tabel Risiko dan Mitigasi

| Risiko | Mitigasi yang diimplementasikan |
|--------|---------------------------------|
| Bocor data pengguna | `InputSanitizer` menolak NIK dan nomor telepon sebelum request; system prompt melarang data pribadi; API key di secure storage dan hanya 4 karakter terakhir yang ditampilkan |
| Biaya melonjak | Batas 20 pesan per hari (`DailyUsageStore`); riwayat dibatasi 12 pesan (`kMaxHistoryMessages`). Token "thinking" model ikut dihitung sebagai biaya |
| API error / down | Pemetaan error (timeout, offline, 400, 401/403, 429, 5xx) ke pesan ramah berbahasa Indonesia; pengguna dapat mengirim ulang |
| Respons tidak relevan / diblokir | Parsing null-safe; penanganan `blockReason`, candidates kosong, dan teks kosong dengan pesan fallback |

---

## Refleksi

1. **Fitur AI yang diintegrasikan dan alasannya:** Chat asisten kampus, karena paling relevan untuk tanya-jawab informasi kampus di Campus Notify dan paling mudah diuji end-to-end.
2. **Perlindungan privasi:** Input disanitasi (NIK dan nomor telepon ditolak sebelum dikirim), system prompt melarang data pribadi, API key di secure storage, dan hanya teks chat yang dikirim ke API.
3. **Fallback jika AI error:** Pesan error ramah per jenis kegagalan (offline, timeout, key tidak valid, kuota, server), pengguna bisa mencoba lagi, dan batas harian mencegah biaya berlebih.
4. **Pelajaran UX fitur AI:** Pengguna perlu umpan balik yang jelas (loading, pesan error spesifik, status API key). Urutan pengecekan juga berpengaruh: saat key kosong, pesan sensitif belum sempat diuji sanitasinya.

### Checklist Verifikasi Mandiri

- [x] Prompt sistem, user prompt, dan output awal AI di [docs/ai-log.md](docs/ai-log.md)
- [x] `flutter analyze` bersih, `flutter test` hijau
- [x] Tabel risiko dan mitigasi privasi serta biaya
- [x] Screenshot bukti di folder `screenshots/`
