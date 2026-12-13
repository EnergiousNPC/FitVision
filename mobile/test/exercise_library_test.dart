import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fitvision/screens/exercises/exercise_details_screen.dart';
import 'package:fitvision/screens/home/home_screen.dart';

Future<void> _openExerciseLibrary(WidgetTester tester) async {
  await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.byIcon(Icons.sports_gymnastics_outlined),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('search filters exercise names', (WidgetTester tester) async {
    await _openExerciseLibrary(tester);

    await tester.enterText(find.byType(TextField), 'Dumbbell Bench Press');
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(Card),
        matching: find.text('Dumbbell Bench Press'),
      ),
      findsOneWidget,
    );
    expect(find.text('Push-Up'), findsNothing);
  });

  testWidgets('category filter shows exercises in that category', (
    WidgetTester tester,
  ) async {
    await _openExerciseLibrary(tester);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Back'));
    await tester.pumpAndSettle();

    expect(find.text('Bent-Over Row'), findsOneWidget);
    expect(find.text('Lat Pulldown'), findsOneWidget);
    expect(find.text('Push-Up'), findsNothing);
  });

  testWidgets('selecting an exercise opens its details', (
    WidgetTester tester,
  ) async {
    await _openExerciseLibrary(tester);

    await tester.tap(find.text('Push-Up'));
    await tester.pumpAndSettle();

    expect(find.byType(ExerciseDetailsScreen), findsOneWidget);
    expect(find.text('Target muscles'), findsOneWidget);
    expect(find.text('Chest · Triceps · Shoulders'), findsOneWidget);
    expect(find.text('How to do it'), findsOneWidget);
    expect(find.textContaining('Start in a high plank'), findsOneWidget);
  });

  testWidgets('exercise library fits a narrow viewport', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    await _openExerciseLibrary(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Exercise library'), findsOneWidget);
    expect(find.text('Push-Up'), findsOneWidget);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
