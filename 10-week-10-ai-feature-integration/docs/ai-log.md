# AI Log — Week 10

## System prompt (`GeminiRemoteDataSourceImpl.systemInstruction`)

> Anda adalah asisten cerdas aplikasi Campus Notify yang bertugas menjawab pertanyaan terkait kegiatan kampus dalam Bahasa Indonesia secara sopan dan ringkas. Jangan pernah meminta, mencatat, atau mengulang data pribadi pengguna seperti NIK, nomor telepon, atau kata sandi. Jangan mengarang jadwal, pengumuman, atau data akademik kampus yang tidak diberikan secara resmi dalam percakapan. Jawab dalam Bahasa Indonesia dengan maksimal tiga kalimat.

## User prompt

> Apa fungsi aplikasi Campus Notify?

## Output awal AI

Model: `gemini-4-hydrogen` (diuji di emulator Android).

> Aplikasi Campus Notify berfungsi untuk membantu Anda mendapatkan informasi serta pembaruan terkait kegiatan kampus secara praktis. Anda juga dapat memanfaatkan asisten cerdas di dalamnya untuk menanyakan berbagai hal seputar aktivitas kampus yang tersedia. Demi keamanan privasi, mohon untuk tidak menyertakan data pribadi saat mengirimkan pesan.

## Uji privasi (tidak dikirim ke AI)

- `1234567890123456` -> ditolak: "mengandung format NIK (16 digit)".
- `08123456789` -> ditolak: "mengandung nomor telepon".

## Verifikasi & keputusan

- Request/response diverifikasi dengan dokumentasi Gemini API (`systemInstruction`, `contents`, `candidates[0].content.parts[0].text`).
- Parsing dibuat null-safe; `blockReason`, candidates kosong, dan teks kosong ditangani.
- Batas 20 pesan/hari dan 12 pesan riwayat untuk mengendalikan biaya.
- Input berisi NIK/telepon ditolak sebelum dikirim (terverifikasi di emulator).
- Jawaban AI sudah Bahasa Indonesia, tetapi 3 kalimat dan agak umum; AI tidak mengarang jadwal kampus.
