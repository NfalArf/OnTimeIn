import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nama_project/main.dart';
import 'package:nama_project/widgets/scratchpad_sketch.dart';
import 'package:nama_project/widgets/task_card.dart';

import 'support/fake_task_reminder_service.dart';
import 'support/in_memory_app_data.dart';

Future<InMemoryAppData> _signIn(WidgetTester tester) async {
  final appData = InMemoryAppData.create();
  await tester.pumpWidget(
    OnTimeInApp(
      dataRepository: appData.repository,
      reminderService: FakeTaskReminderService(),
    ),
  );
  await tester.enterText(
    find.byType(TextFormField).at(0),
    'student@example.com',
  );
  await tester.enterText(find.byType(TextFormField).at(1), 'password123');
  await tester.ensureVisible(find.text('Masuk'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Masuk'));
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
  return appData;
}

void main() {
  testWidgets('scratchpad saved from home appears on its task card', (
    WidgetTester tester,
  ) async {
    const urlLauncherChannel = MethodChannel('plugins.flutter.io/url_launcher');
    final urlLauncherCalls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      urlLauncherChannel,
      (call) async {
        urlLauncherCalls.add(call);
        return true;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        urlLauncherChannel,
        null,
      ),
    );

    final appData = await _signIn(tester);
    addTearDown(appData.dispose);

    await tester.drag(find.byType(ListView).first, const Offset(0, -260));
    await tester.pumpAndSettle();
    final scratchpadButton = find.text('Scratchpad').first;
    await tester.ensureVisible(scratchpadButton);
    await tester.pumpAndSettle();
    await tester.tap(scratchpadButton);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField).at(0),
      'Rancang struktur laporan',
    );
    await tester.enterText(
      find.byType(TextField).at(1),
      'Dokumentasi untuk memahami topik.',
    );
    await tester.enterText(
      find.byType(TextFormField).last,
      'https://example.com/referensi',
    );
    final sketchCanvas = find.byKey(const ValueKey('scratchpad-canvas'));
    await tester.ensureVisible(sketchCanvas);
    await tester.pumpAndSettle();
    expect(tester.getSize(sketchCanvas).height, 240);
    expect(tester.getSize(sketchCanvas).width, greaterThan(100));
    await tester.tap(sketchCanvas);
    await tester.pump();
    await tester.dragFrom(tester.getCenter(sketchCanvas), const Offset(70, 0));
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Hapus'))
          .onPressed,
      isNotNull,
    );
    await tester.drag(find.byType(ListView).last, const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Scratchpad'));
    await tester.pumpAndSettle();

    expect(find.text('Scratchpad berhasil disimpan'), findsOneWidget);
    expect(find.text('Rancang struktur laporan'), findsOneWidget);
    expect(find.text('Edit Scratchpad'), findsOneWidget);
    expect(find.text('Referensi'), findsOneWidget);
    expect(find.text('Tautan'), findsOneWidget);
    await tester.tap(find.text('Tautan'));
    await tester.pumpAndSettle();
    expect(urlLauncherCalls, hasLength(1));
    expect(urlLauncherCalls.single.method, 'launch');
    expect(
      (urlLauncherCalls.single.arguments as Map<Object?, Object?>)['url'],
      'https://example.com/referensi',
    );
    expect(find.byType(ScratchpadSketch), findsOneWidget);
    expect(
      tester
          .widget<TaskCard>(find.byType(TaskCard).first)
          .task
          .scratchpad!
          .strokes,
      isNotEmpty,
    );

    final deleteScratchpadButton = find.text('Hapus Scratchpad');
    await tester.ensureVisible(deleteScratchpadButton);
    await tester.pumpAndSettle();
    await tester.tap(deleteScratchpadButton);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus Scratchpad'));
    await tester.pumpAndSettle();

    expect(find.text('Scratchpad berhasil dihapus'), findsOneWidget);
    expect(find.text('Rancang struktur laporan'), findsNothing);
    expect(
      tester.widget<TaskCard>(find.byType(TaskCard).first).task.scratchpad,
      isNull,
    );
  });

  testWidgets('scratchpad rejects an invalid URL and allows a valid link', (
    WidgetTester tester,
  ) async {
    final appData = await _signIn(tester);
    addTearDown(appData.dispose);
    await tester.drag(find.byType(ListView).first, const Offset(0, -260));
    await tester.pumpAndSettle();
    final scratchpadButton = find.text('Scratchpad').first;
    await tester.ensureVisible(scratchpadButton);
    await tester.pumpAndSettle();
    await tester.tap(scratchpadButton);
    await tester.pumpAndSettle();

    final urlField = find.byType(TextFormField).last;
    await tester.enterText(urlField, 'not-a-url');
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Scratchpad'));
    await tester.pumpAndSettle();
    expect(
      find.text('Masukkan URL valid (contoh: https://contoh.com).'),
      findsOneWidget,
    );

    await tester.ensureVisible(urlField);
    await tester.enterText(urlField, 'https://example.com/path');
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Scratchpad'));
    await tester.pumpAndSettle();
    expect(find.text('Scratchpad berhasil disimpan'), findsOneWidget);
    expect(find.text('Tautan'), findsOneWidget);
  });

  testWidgets('focus timer can be opened from the Focus tab', (
    WidgetTester tester,
  ) async {
    final appData = await _signIn(tester);
    addTearDown(appData.dispose);

    await tester.tap(find.text('Focus').last);
    await tester.pumpAndSettle();
    expect(
      find.text('Pilih tugas untuk memulai sesi Pomodoro 25 menit.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Mulai').first);
    await tester.pumpAndSettle();
    expect(find.text('Focus Timer'), findsOneWidget);
    expect(find.text('25:00'), findsOneWidget);
    expect(find.text('Mulai fokus'), findsOneWidget);

    await tester.tap(find.text('Mulai fokus'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('24:58'), findsOneWidget);

    await tester.tap(find.byTooltip('Minimalkan timer'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('mini-focus-timer')), findsOneWidget);
    expect(find.text('24:58'), findsOneWidget);

    await tester.tap(find.text('Mata Kuliah').last);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    expect(_miniTimerSeconds(tester), lessThan(24 * 60 + 58));

    await tester.tap(find.byKey(const ValueKey('mini-focus-timer')));
    await tester.pump();
    expect(find.byTooltip('Jeda timer'), findsOneWidget);
    expect(find.byTooltip('Reset timer'), findsOneWidget);
    expect(find.byTooltip('Selesaikan timer'), findsOneWidget);
    expect(
      tester.getTopLeft(find.byTooltip('Jeda timer')).dy,
      lessThan(tester.getTopLeft(find.byTooltip('Reset timer')).dy),
    );
    expect(
      tester.getTopLeft(find.byTooltip('Reset timer')).dy,
      lessThan(tester.getTopLeft(find.byTooltip('Selesaikan timer')).dy),
    );

    await tester.tap(find.byTooltip('Jeda timer'));
    await tester.pump();
    expect(find.byTooltip('Lanjutkan timer'), findsOneWidget);
    await tester.tap(find.byTooltip('Lanjutkan timer'));
    await tester.pump(const Duration(seconds: 2));

    await tester.tap(find.byTooltip('Reset timer'));
    await tester.pump();
    expect(find.text('25:00'), findsOneWidget);
    await tester.tap(find.byTooltip('Lanjutkan timer'));
    await tester.pump(const Duration(seconds: 2));

    await tester.tap(find.byTooltip('Selesaikan timer'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Focus').last);
    await tester.pumpAndSettle();
    expect(find.text('2 detik tercatat'), findsOneWidget);
  });
}

int _miniTimerSeconds(WidgetTester tester) {
  final timerText = tester
      .widget<Text>(
        find.descendant(
          of: find.byKey(const ValueKey('mini-focus-timer')),
          matching: find.byType(Text),
        ),
      )
      .data!;
  final parts = timerText.split(':');
  return int.parse(parts[0]) * 60 + int.parse(parts[1]);
}
