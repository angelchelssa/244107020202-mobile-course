import 'dart:io';

import 'package:dio/dio.dart';

import '../../../../core/failures.dart';
import '../../ai_chat_constants.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/services/input_sanitizer.dart';
import '../models/chat_message_model.dart';
import 'api_key_store.dart';
import 'daily_usage_store.dart';

abstract class GeminiRemoteDataSource {
  Future<String> generateContent({
    required List<ChatMessage> history,
    required String text,
    String? model,
  });
}

class GeminiRemoteDataSourceImpl implements GeminiRemoteDataSource {
  GeminiRemoteDataSourceImpl({
    required this.dio,
    required this.apiKeyStore,
    DailyUsageStore? dailyUsageStore,
    InputSanitizer? inputSanitizer,
  }) : _dailyUsageStore = dailyUsageStore ?? DailyUsageStore(),
       _inputSanitizer = inputSanitizer ?? const InputSanitizer();

  final Dio dio;
  final ApiKeyStore apiKeyStore;
  final DailyUsageStore _dailyUsageStore;
  final InputSanitizer _inputSanitizer;

  /// Instruksi sistem: Bahasa Indonesia, maksimal 3 kalimat,
  /// tidak meminta/mengulang data pribadi, tidak mengarang data kampus.
  static const systemInstruction =
      'Anda adalah asisten cerdas aplikasi Campus Notify yang bertugas menjawab pertanyaan terkait kegiatan kampus dalam Bahasa Indonesia secara sopan dan ringkas. '
      'Jangan pernah meminta, mencatat, atau mengulang data pribadi pengguna seperti NIK, nomor telepon, atau kata sandi. '
      'Jangan mengarang jadwal, pengumuman, atau data akademik kampus yang tidak diberikan secara resmi dalam percakapan. '
      'Jawab dalam Bahasa Indonesia dengan maksimal tiga kalimat.';

  @override
  Future<String> generateContent({
    required List<ChatMessage> history,
    required String text,
    String? model,
  }) async {
    // 1. Sanitasi Input: tolak NIK 16 digit atau nomor telepon Indonesia sebelum request dikirim
    final sanitizationError = _inputSanitizer.validate(text);
    if (sanitizationError != null) {
      throw sanitizationError;
    }

    // 2. Cek Batas Harian: maksimal kDailyMessageLimit (20 pesan per hari)
    final hasQuota = await _dailyUsageStore.hasRemainingQuota();
    if (!hasQuota) {
      throw const AiChatFailure(
        'Batas harian pengiriman pesan AI (20 pesan per hari) telah tercapai. Silakan coba kembali besok.',
      );
    }

    // 3. Cek API Key
    final apiKey = await apiKeyStore.readApiKey();
    if (apiKey == null || apiKey.trim().isEmpty) {
      throw const AiChatFailure(
        'API Key Gemini belum diatur. Harap masukkan API Key Anda di menu Pengaturan API Key.',
      );
    }

    // Menggunakan konstanta kGeminiModel terpusat
    final activeModel = model ?? kGeminiModel;

    // 4. Batasi riwayat yang dikirim ke API maksimal kMaxHistoryMessages (12 pesan terakhir)
    final limitedHistory = history.length > kMaxHistoryMessages
        ? history.sublist(history.length - kMaxHistoryMessages)
        : history;

    final contents = <Map<String, dynamic>>[];
    for (final message in limitedHistory) {
      contents.add(ChatMessageModel.fromEntity(message).toGeminiContent());
    }

    // Tambahkan pesan pengguna saat ini
    contents.add({
      'role': 'user',
      'parts': [
        {'text': text},
      ],
    });

    final payload = {
      'systemInstruction': {
        'parts': [
          {'text': systemInstruction},
        ],
      },
      'contents': contents,
    };

    try {
      final response = await dio.post(
        'models/$activeModel:generateContent',
        data: payload,
      );

      final data = response.data;
      if (data == null) {
        throw const AiChatFailure(
          'Tidak ada data respons yang diterima dari Gemini API.',
        );
      }

      final Map<String, dynamic> responseMap = data is Map<String, dynamic>
          ? data
          : Map<String, dynamic>.from(data as Map);

      // Cek apakah ada promptFeedback.blockReason
      final promptFeedback = responseMap['promptFeedback'];
      if (promptFeedback is Map && promptFeedback['blockReason'] != null) {
        final reason = promptFeedback['blockReason'];
        throw AiChatFailure(
          'Permintaan tidak dapat diproses karena terblokir kebijakan keamanan: $reason.',
        );
      }

      // Parsing candidates secara null-safe tanpa akses langsung candidates[0]
      final candidates = responseMap['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) {
        throw const AiChatFailure(
          'Model tidak menghasilkan respon untuk pesan ini. Silakan coba kembali.',
        );
      }

      final firstCandidate = candidates.firstOrNull;
      if (firstCandidate is! Map) {
        throw const AiChatFailure('Format respon dari server tidak sesuai.');
      }

      final content = firstCandidate['content'];
      if (content is! Map) {
        throw const AiChatFailure('Format konten respon tidak ditemukan.');
      }

      final parts = content['parts'] as List<dynamic>?;
      if (parts == null || parts.isEmpty) {
        throw const AiChatFailure('Bagian teks respon dari Gemini kosong.');
      }

      final firstPart = parts.firstOrNull;
      if (firstPart is! Map) {
        throw const AiChatFailure('Format bagian teks respon tidak sesuai.');
      }

      final textOutput = firstPart['text'] as String?;
      if (textOutput == null || textOutput.trim().isEmpty) {
        throw const AiChatFailure(
          'Teks respon yang diterima dari Gemini kosong.',
        );
      }

      // Catat penggunaan pesan harian setelah request berhasil
      await _dailyUsageStore.incrementUsage();

      return textOutput.trim();
    } on DioException catch (e) {
      throw _mapDioException(e);
    } on Failure {
      rethrow;
    } catch (e) {
      throw AiChatFailure('Terjadi kesalahan saat memproses respon AI: $e');
    }
  }

  Failure _mapDioException(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return const NetworkFailure(
        'Koneksi ke Gemini API batas waktu habis (timeout). Silakan periksa koneksi Anda dan coba lagi.',
      );
    }

    if (e.type == DioExceptionType.connectionError ||
        e.error is SocketException) {
      return const NetworkFailure(
        'Tidak dapat terhubung ke jaringan internet. Pastikan perangkat terhubung ke internet.',
      );
    }

    final statusCode = e.response?.statusCode;

    // Status 400 dipetakan ke AiChatFailure spesifik sesuai permintaan
    if (statusCode == 400) {
      return const AiChatFailure('Permintaan tidak valid atau API key salah.');
    }

    if (statusCode == 401 || statusCode == 403) {
      return const AiChatFailure(
        'API Key Gemini tidak valid atau tidak memiliki akses (HTTP 401/403). Periksa kembali API Key Anda.',
      );
    }

    if (statusCode == 429) {
      return const AiChatFailure(
        'Batas kuota Gemini tercapai (HTTP 429 Too Many Requests). Silakan tunggu beberapa saat sebelum mencoba lagi.',
      );
    }

    if (statusCode != null && statusCode >= 500) {
      return const AiChatFailure(
        'Server Gemini sedang mengalami gangguan sementara (HTTP 5xx). Silakan coba lagi nanti.',
      );
    }

    final dynamic responseData = e.response?.data;
    if (responseData is Map && responseData['error'] != null) {
      final errorObj = responseData['error'];
      if (errorObj is Map && errorObj['message'] != null) {
        return AiChatFailure('Gemini Error: ${errorObj['message']}');
      }
    }

    return AiChatFailure(
      'Gagal menghubungi Gemini: ${e.message ?? 'Terjadi kesalahan jaringan'}',
    );
  }
}
