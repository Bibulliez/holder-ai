import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:holder_ai/main.dart';
import 'package:holder_ai/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Beranda Holder AI tampil: judul + Ruang Grup + Tambah Akun',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await HolderStore.load();

    await tester.pumpWidget(HolderApp(store: store));

    expect(find.text('Holder AI'), findsOneWidget);
    expect(find.text('Ruang Grup'), findsOneWidget);
    expect(find.text('Tambah Akun'), findsOneWidget);
    expect(find.textContaining('Belum ada akun.'), findsOneWidget);

    // Dialog cara pakai bisa dibuka.
    await tester.tap(find.byIcon(Icons.help_outline));
    await tester.pumpAndSettle();
    expect(find.text('Cara pakai Holder AI'), findsOneWidget);
  });
}
