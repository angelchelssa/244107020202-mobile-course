import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Helper untuk menginisialisasi in-memory mock storage bawaan flutter_secure_storage.
FlutterSecureStorage setupMockSecureStorage([
  Map<String, String>? initialValues,
]) {
  FlutterSecureStorage.setMockInitialValues(initialValues ?? {});
  return const FlutterSecureStorage();
}
