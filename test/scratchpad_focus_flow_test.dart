import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nama_project/main.dart';
import 'package:nama_project/models/task.dart';
import 'package:nama_project/screens/detail_screen.dart';
import 'package:nama_project/screens/focus_timer_screen.dart';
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
    await tester.tap(find.byKey(const ValueKey('add-free-sketch')));
    await tester.pumpAndSettle();
    final sketchCanvas = find.byKey(const ValueKey('free-sketch-canvas'));
    final sketchCanvasSize = tester.getSize(sketchCanvas);
    expect(sketchCanvasSize.height, greaterThan(250));
    expect(sketchCanvasSize.height, greaterThan(sketchCanvasSize.width));
    expect(sketchCanvasSize.width, greaterThan(100));
    await tester.dragFrom(tester.getCenter(sketchCanvas), const Offset(70, 0));
    await tester.tap(find.byKey(const ValueKey('open-color-picker')));
    await tester.pumpAndSettle();
    final redSwatch = find.byTooltip('Warna Merah');
    await tester.ensureVisible(redSwatch);
    await tester.tap(redSwatch);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-brush-size-picker')));
    await tester.pumpAndSettle();
    final brushSize8 = find.byKey(const ValueKey('brush-size-8'));
    await tester.ensureVisible(brushSize8);
    await tester.tap(brushSize8);
    await tester.pumpAndSettle();
    await tester.dragFrom(
      tester.getTopLeft(sketchCanvas) + const Offset(60, 120),
      const Offset(70, 30),
    );
    await tester.tap(find.text('Simpan sketsa'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Hapus'))
          .onPressed,
      isNotNull,
    );
    expect(
      find.byKey(const ValueKey('scratchpad-canvas-preview')),
      findsOneWidget,
    );
    await tester.drag(find.byType(ListView).last, const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Scratchpad'));
    await tester.pumpAndSettle();

    expect(find.text('Scratchpad berhasil disimpan'), findsOneWidget);
    expect(find.text('Rancang struktur laporan'), findsOneWidget);
    expect(find.text('Edit Scratchpad'), findsOneWidget);
    final cardSketch = find.byKey(
      const ValueKey('task-card-scratchpad-preview'),
    );
    await tester.ensureVisible(cardSketch);
    final cardSketchSize = tester.getSize(cardSketch);
    expect(cardSketchSize.height, greaterThan(cardSketchSize.width));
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
      hasLength(2),
    );
    final savedSketch = tester
        .widget<TaskCard>(find.byType(TaskCard).first)
        .task
        .scratchpad!;
    expect(savedSketch.strokeColors, [
      const Color(0xFF000000).toARGB32(),
      const Color(0xFFFF0000).toARGB32(),
    ]);
    expect(savedSketch.strokeWidths, [4, 8]);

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
      find.text(
        'Fokus 25 menit, istirahat 5 menit, lalu istirahat panjang setelah 4 Pomodoro.',
      ),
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

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('mini-focus-timer')), findsOneWidget);
    expect(find.text('24:58'), findsOneWidget);

    await tester.tap(find.text('Mata Kuliah').last);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    expect(_miniTimerSeconds(tester), lessThan(24 * 60 + 58));

    await tester.tap(find.byKey(const ValueKey('mini-focus-timer')));
    await tester.pump();
    expect(find.byTooltip('Buka timer'), findsOneWidget);
    expect(find.byTooltip('Jeda timer'), findsOneWidget);
    expect(find.byTooltip('Reset timer'), findsOneWidget);
    expect(find.byTooltip('Selesaikan timer'), findsOneWidget);
    expect(
      tester.getCenter(find.byTooltip('Jeda timer')).dx,
      closeTo(
        tester.getCenter(find.byKey(const ValueKey('mini-focus-timer'))).dx,
        0.1,
      ),
    );
    expect(
      tester.getTopLeft(find.byTooltip('Jeda timer')).dy,
      lessThan(tester.getTopLeft(find.byTooltip('Reset timer')).dy),
    );
    expect(
      tester.getTopLeft(find.byTooltip('Reset timer')).dy,
      lessThan(tester.getTopLeft(find.byTooltip('Selesaikan timer')).dy),
    );

    await tester.tap(find.byKey(const ValueKey('mini-focus-timer')));
    await tester.pump();
    expect(find.byTooltip('Jeda timer'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('mini-focus-timer')));
    await tester.pump();
    await tester.tap(find.byTooltip('Buka timer'));
    await tester.pumpAndSettle();
    expect(find.text('Focus Timer'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Jeda timer'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('mini-focus-timer')));
    await tester.pump();
    expect(find.byTooltip('Jeda timer'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('mini-focus-timer')));
    await tester.pump();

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

  testWidgets('focus timer takes a long break after four Pomodoros', (
    WidgetTester tester,
  ) async {
    final task = Task(
      id: 2,
      title: 'Pomodoro cycle task',
      course: 'Mobile Programming',
      deadline: DateTime.now().add(const Duration(days: 1)),
      priority: TaskPriority.normal,
    );
    final session = FocusTimerSession(task);
    addTearDown(session.dispose);

    session.toggleTimer();
    for (
      var completedSessions = 1;
      completedSessions <= 4;
      completedSessions++
    ) {
      await tester.pump(const Duration(minutes: 25));
      expect(session.isFocusPeriod, isFalse);
      expect(session.completedFocusSessions, completedSessions);
      expect(session.focusLogs, hasLength(completedSessions));

      if (completedSessions < 4) {
        expect(session.isLongBreak, isFalse);
        expect(session.remaining, const Duration(minutes: 5));
        await tester.pump(const Duration(minutes: 5));
        expect(session.isFocusPeriod, isTrue);
      } else {
        expect(session.isLongBreak, isTrue);
        expect(session.remaining, const Duration(minutes: 15));
      }
    }

    await tester.pump(const Duration(minutes: 15));
    expect(session.isFocusPeriod, isTrue);
    expect(session.isLongBreak, isFalse);
    expect(session.completedFocusSessions, 0);
    expect(session.remaining, const Duration(minutes: 25));
  });

  testWidgets('focus timer from task detail can be minimized with back', (
    WidgetTester tester,
  ) async {
    final task = Task(
      id: 1,
      title: 'Focus test task',
      course: 'Mobile Programming',
      deadline: DateTime.now().add(const Duration(days: 1)),
      priority: TaskPriority.normal,
    );
    await tester.pumpWidget(MaterialApp(home: DetailScreen(task: task)));
    await tester.pumpAndSettle();
    expect(find.text('Task Detail'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -1600));
    await tester.pumpAndSettle();
    final startButton = find.text('Mulai Focus Timer');
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mulai fokus'));
    await tester.pump(const Duration(seconds: 2));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Task Detail'), findsOneWidget);
    expect(find.byKey(const ValueKey('mini-focus-timer')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('mini-focus-timer')));
    await tester.pump();
    expect(find.byTooltip('Buka timer'), findsOneWidget);
    await tester.tap(find.byTooltip('Buka timer'));
    await tester.pumpAndSettle();
    expect(find.text('Focus Timer'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Task Detail'), findsOneWidget);
    expect(find.byKey(const ValueKey('mini-focus-timer')), findsOneWidget);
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
