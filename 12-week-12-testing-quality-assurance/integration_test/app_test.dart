import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:week5_offline_notes/main.dart' as app;
import 'package:week5_offline_notes/widgets/note_form_dialog.dart';
import 'package:week5_offline_notes/widgets/note_tile.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // Simpan bukti hanya saat diminta pada Simulator iOS.
  Future<void> screenshot(String name) async {
    if (!const bool.fromEnvironment('W12_SCREENSHOTS') || !Platform.isIOS) {
      return;
    }
    final bytes = await binding.takeScreenshot(name);
    await File('${Directory.systemTemp.path}/$name.png').writeAsBytes(bytes);
  }

  testWidgets('judul dan isi catatan baru sama di daftar dan detail', (
    tester,
  ) async {
    final title = 'Praktikum ${DateTime.now().millisecondsSinceEpoch}';
    const body = 'Bawa kabel data untuk demo Flutter.';
    app.main();
    await tester.pumpAndSettle();
    expect(find.text(title), findsNothing);

    await tester.tap(find.text('Tambah Catatan'));
    await tester.pumpAndSettle();
    final fields = find.descendant(
      of: find.byType(AddNoteDialog),
      matching: find.byType(TextField),
    );
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.first, title);
    await tester.enterText(fields.last, body);
    await tester.pumpAndSettle();
    await screenshot('integrasi_form');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    final row = find.widgetWithText(NoteTile, title);
    expect(row, findsOneWidget);
    expect(find.descendant(of: row, matching: find.text(body)), findsOneWidget);
    await screenshot('integrasi_daftar');

    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    expect(find.text('Detail Catatan'), findsOneWidget);
    expect(find.text(title), findsOneWidget);
    expect(find.text(body), findsOneWidget);
    expect(find.text('Status: Belum tersinkron'), findsOneWidget);
    await screenshot('integrasi_detail');

    // Hanya hapus baris yang dibuat oleh pengujian ini.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: row, matching: find.byTooltip('Hapus catatan')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Offline Notes'), findsOneWidget);
    expect(find.text(title), findsNothing);
    expect(find.text('Coba lagi'), findsNothing);
  });
}
