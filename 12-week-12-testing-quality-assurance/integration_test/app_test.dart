import 'package:campu_notify/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Memompa frame secara bertahap saat menunggu operasi platform channel
/// (misalnya enkripsi FlutterSecureStorage pada Android Keystore) selesai.
Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) {
      await tester.pumpAndSettle();
      return;
    }
  }
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'alur end-to-end: login -> buka Daftar Tugas Kampus -> validasi -> tambah & selesaikan tugas',
    (tester) async {
      app.disablePushInitForTesting = true;
      await app.main();

      // Tunggu inisialisasi awal SecureStorage menuju LoginPage atau HomePage
      await _pumpUntilFound(
        tester,
        find.byWidgetPredicate(
          (w) =>
              w is Text &&
              (w.data == 'Login Campus Notify' || w.data == 'Anda sudah login'),
        ),
      );

      // Jika sesi sebelumnya masih tersimpan di emulator, logout lebih dulu
      // agar alur autentikasi dari halaman Login tetap teruji utuh.
      final logoutBtn = find.byKey(const Key('logout-button'));
      if (logoutBtn.evaluate().isNotEmpty) {
        await tester.tap(logoutBtn);
        await _pumpUntilFound(tester, find.text('Login Campus Notify'));
      }

      // 1. Login dengan kredensial mahasiswa valid
      expect(find.text('Login Campus Notify'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('login-email-field')),
        'mahasiswa@polinema.ac.id',
      );
      await tester.enterText(
        find.byKey(const Key('login-password-field')),
        'rahasia123',
      );
      await tester.tap(find.byKey(const Key('login-submit-button')));
      await _pumpUntilFound(tester, find.text('Anda sudah login'));

      // 2. Pastikan masuk ke HomePage lalu navigasi ke Daftar Tugas Kampus
      expect(find.text('Anda sudah login'), findsOneWidget);
      await tester.tap(find.byKey(const Key('open-tasks-button')));
      await tester.pumpAndSettle();

      expect(find.text('Daftar Tugas Kampus'), findsOneWidget);

      // 3. Coba simpan input kosong untuk memverifikasi pencegahan regresi validasi
      await tester.tap(find.byKey(const Key('save-task-button')));
      await tester.pumpAndSettle();
      expect(find.text('Judul tugas tidak boleh kosong.'), findsOneWidget);

      // 4. Tambahkan tugas kampus baru yang valid
      await tester.enterText(
        find.byKey(const Key('task-title-field')),
        'Laporan Praktikum Minggu 12',
      );
      await tester.tap(find.byKey(const Key('save-task-button')));
      await _pumpUntilFound(
        tester,
        find.text('Laporan Praktikum Minggu 12'),
      );

      expect(find.text('Laporan Praktikum Minggu 12'), findsOneWidget);

      // 5. Tandai tugas selesai dan pastikan status Checkbox berubah
      final checkboxFinder = find.byKey(const Key('toggle-task-task-1'));
      await tester.tap(checkboxFinder);
      await tester.pumpAndSettle();

      final checkbox = tester.widget<Checkbox>(checkboxFinder);
      expect(checkbox.value, isTrue);
    },
  );
}
