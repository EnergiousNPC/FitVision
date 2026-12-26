import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:fitvision/screens/home/home_screen.dart';
import 'package:fitvision/screens/workouts/weekly_workout_schedule.dart';
import 'package:fitvision/services/api_service.dart';

http.Response _successResponse(Object? data) {
  return http.Response(
    jsonEncode({'success': true, 'data': data}),
    200,
    headers: {'content-type': 'application/json'},
  );
}

ApiService _apiWith(
  Future<http.Response> Function(http.Request request) handler,
) {
  return ApiService(
    client: MockClient(handler),
    baseUrl: 'http://localhost/api',
  );
}

Map<String, dynamic> _session({int dayNumber = 1, String focus = 'Full Body'}) {
  return {
    'id': 42,
    'day_number': dayNumber,
    'focus': focus,
    'duration_minutes': 45,
    'exercises': [
      {
        'exercise': {'id': 7, 'name': 'Bodyweight Squat'},
        'sets': 3,
        'reps': 12,
        'duration_seconds': 40,
      },
    ],
  };
}

void main() {
  test('calendar week navigation preserves Monday midnight boundaries', () {
    final yearBoundary = calculateCalendarWeekStart(DateTime(2026, 1, 1));
    expect(yearBoundary, DateTime(2025, 12, 29));
    expect(
      calculateCalendarWeekStart(DateTime(2026, 1, 1), weekOffset: 1),
      DateTime(2026, 1, 5),
    );

    final springWeek = calculateCalendarWeekStart(
      DateTime(2026, 3, 9),
      weekOffset: -1,
    );
    expect(springWeek, DateTime(2026, 3, 2));
    expect(springWeek.hour, 0);

    final fallWeek = calculateCalendarWeekStart(
      DateTime(2026, 10, 26),
      weekOffset: 1,
    );
    expect(fallWeek, DateTime(2026, 11, 2));
    expect(fallWeek.hour, 0);
  });

  testWidgets('empty plan displays an empty schedule state', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: WeeklyWorkoutSchedule(planName: 'Plan', sessions: []),
        ),
      ),
    );

    expect(
      find.text('No workouts are scheduled in this plan yet.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('schedule-next-week')), findsNothing);
  });

  testWidgets('selecting a scheduled day shows session and exercise details', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WeeklyWorkoutSchedule(
            planName: 'Beginner Strength Plan',
            sessions: [_session()],
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('schedule-day-1')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Monday,'), findsOneWidget);
    expect(find.text('Full Body'), findsOneWidget);
    expect(find.text('Beginner Strength Plan'), findsOneWidget);
    expect(find.text('45 min'), findsOneWidget);
    expect(find.text('Bodyweight Squat'), findsOneWidget);
    expect(
      find.text('3 sets x 12 reps · Timed set: 40 sec per set'),
      findsOneWidget,
    );
  });

  testWidgets('start action returns the selected session', (
    WidgetTester tester,
  ) async {
    Map<String, dynamic>? startedSession;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WeeklyWorkoutSchedule(
            planName: 'Plan',
            sessions: [_session()],
            onStartWorkout: (session, _) => startedSession = session,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('schedule-day-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start Workout'));

    expect(startedSession?['id'], 42);
    expect(startedSession?['focus'], 'Full Body');
  });

  testWidgets('week controls navigate while retaining the selected weekday', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WeeklyWorkoutSchedule(planName: 'Plan', sessions: [_session()]),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('schedule-day-1')));
    await tester.pumpAndSettle();
    final firstWeek = tester.widget<Text>(
      find.byKey(const ValueKey('schedule-week-range')),
    );

    await tester.tap(find.byKey(const ValueKey('schedule-next-week')));
    await tester.pumpAndSettle();
    final nextWeek = tester.widget<Text>(
      find.byKey(const ValueKey('schedule-week-range')),
    );

    expect(nextWeek.data, isNot(firstWeek.data));
    expect(find.textContaining('Monday,'), findsOneWidget);
    expect(find.text('Full Body'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('schedule-previous-week')));
    await tester.pumpAndSettle();
    final previousWeek = tester.widget<Text>(
      find.byKey(const ValueKey('schedule-week-range')),
    );
    expect(previousWeek.data, firstWeek.data);
  });

  testWidgets('schedule API error shows retry and recovers', (
    WidgetTester tester,
  ) async {
    var planRequests = 0;
    final api = _apiWith((request) async {
      if (request.method == 'GET' && request.url.path == '/api/plans') {
        planRequests++;
        if (planRequests < 3) {
          return http.Response(
            jsonEncode({
              'success': false,
              'error': 'Schedule service unavailable.',
            }),
            503,
            headers: {'content-type': 'application/json'},
          );
        }
        return _successResponse([]);
      }
      return _successResponse(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(api: api, token: 'test-token'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Workouts'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Schedule service unavailable.'), findsOneWidget);
    expect(find.text('Retry loading schedule'), findsOneWidget);

    await tester.tap(find.text('Retry loading schedule'));
    await tester.pumpAndSettle();

    expect(planRequests, 3);
    expect(find.text('Schedule service unavailable.'), findsNothing);
    expect(find.textContaining('No saved weekly plan yet.'), findsOneWidget);
  });

  testWidgets(
    'Monday-Sunday mapping starts the right day and clarifies recurring plan',
    (WidgetTester tester) async {
      Map<String, dynamic>? startedSession;
      final mondaySession = {
        ..._session(dayNumber: 1, focus: 'Upper Body'),
        'id': 101,
      };
      final sundaySession = {
        ..._session(dayNumber: 7, focus: 'Active Recovery'),
        'id': 107,
      };

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: WeeklyWorkoutSchedule(
                planName: 'Weekly Plan',
                sessions: [mondaySession, sundaySession],
                onStartWorkout: (session, _) => startedSession = session,
              ),
            ),
          ),
        ),
      );

      expect(
        find.textContaining('not date-specific appointments'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('schedule-day-1')));
      await tester.pumpAndSettle();
      expect(find.text('Upper Body'), findsOneWidget);
      await tester.tap(find.text('Start Workout'));
      expect(startedSession?['id'], 101);
      expect(startedSession?['day_number'], 1);

      await tester.tap(find.byKey(const ValueKey('schedule-day-3')));
      await tester.pumpAndSettle();
      expect(
        find.text('Rest day — no recurring workout scheduled for Wednesdays.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('schedule-day-7')));
      await tester.pumpAndSettle();
      expect(find.text('Active Recovery'), findsOneWidget);
      await tester.tap(find.text('Start Workout'));
      expect(startedSession?['id'], 107);
      expect(startedSession?['day_number'], 7);
    },
  );
}
