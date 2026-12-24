import 'dart:async';
import 'dart:convert';

import 'package:fitvision/screens/progress/progress_screen.dart';
import 'package:fitvision/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response successResponse(Object? data) {
  return http.Response(
    jsonEncode({'success': true, 'data': data}),
    200,
    headers: {'content-type': 'application/json'},
  );
}

ApiService apiWith(
  Future<http.Response> Function(http.Request request) handler,
) {
  return ApiService(baseUrl: 'http://test/api', client: MockClient(handler));
}

void main() {
  test('weekly workout count uses the local Monday-Sunday calendar week', () {
    final logs = [
      {'logged_at': '2026-12-20T08:00:00+00:00'},
      {'logged_at': '2026-12-19T23:30:00+06:00'},
      {'logged_at': '2026-12-13T23:59:59+06:00'},
      {'logged_at': null},
    ];

    expect(
      calculateWeeklyWorkoutCount(logs, now: DateTime(2026, 12, 20, 12)),
      2,
    );
  });

  test(
    'weekly count includes Monday midnight and Sunday late, not next Monday',
    () {
      final logs = [
        {'logged_at': DateTime(2026, 12, 14).toIso8601String()},
        {'logged_at': DateTime(2026, 12, 20, 23, 59, 59).toIso8601String()},
        {'logged_at': DateTime(2026, 12, 21).toIso8601String()},
        {'logged_at': DateTime(2026, 12, 7, 23, 59, 59).toIso8601String()},
      ];

      expect(
        calculateWeeklyWorkoutCount(
          logs,
          now: DateTime(2026, 12, 20, 23, 59, 59),
        ),
        2,
      );
    },
  );

  test(
    'weekly count keeps calendar boundaries through DST transition dates',
    () {
      final springLogs = [
        {'logged_at': DateTime(2026, 3, 2).toIso8601String()},
        {'logged_at': DateTime(2026, 3, 8, 23, 59, 59).toIso8601String()},
        {'logged_at': DateTime(2026, 3, 9).toIso8601String()},
      ];
      final fallLogs = [
        {'logged_at': DateTime(2026, 10, 26).toIso8601String()},
        {'logged_at': DateTime(2026, 11, 1, 23, 59, 59).toIso8601String()},
        {'logged_at': DateTime(2026, 11, 2).toIso8601String()},
      ];

      expect(
        calculateWeeklyWorkoutCount(springLogs, now: DateTime(2026, 3, 8, 12)),
        2,
      );
      expect(
        calculateWeeklyWorkoutCount(fallLogs, now: DateTime(2026, 11, 1, 12)),
        2,
      );
    },
  );

  test('total duration ignores null and invalid values', () {
    expect(
      calculateTotalWorkoutMinutes([
        {'duration_minutes': 35},
        {'duration_minutes': null},
        {'duration_minutes': '40'},
        {'duration_minutes': -5},
        {'duration_minutes': 12.8},
      ]),
      48,
    );
  });

  test('training volume uses reps times weight and handles bodyweight', () {
    expect(
      calculateTrainingVolume([
        {
          'sets': [
            {'reps_completed': 10, 'weight_kg': 20.0},
            {'reps_completed': 8, 'weight_kg': 22.5},
            {'reps_completed': 12, 'weight_kg': 0.0},
            {'reps_completed': null, 'weight_kg': 50.0},
            {'reps_completed': 5, 'weight_kg': -2.0},
          ],
        },
      ]),
      380.0,
    );
  });

  test('exercise progression uses one heaviest weight per workout', () {
    final trends = calculateExerciseWeightProgression([
      {
        'id': 2,
        'logged_at': '2026-12-20T10:00:00+00:00',
        'sets': [
          {'exercise_id': 1, 'exercise_name': 'Bench Press', 'weight_kg': 60},
          {'exercise_name': 'Bench Press', 'weight_kg': 62.5},
        ],
      },
      {
        'id': 1,
        'logged_at': '2026-12-18T10:00:00+00:00',
        'sets': [
          {'exercise_name': 'Bench Press', 'weight_kg': 55},
          {'exercise_name': 'Squat', 'weight_kg': 80},
          {'exercise_name': 'Plank', 'weight_kg': 0},
        ],
      },
    ]);

    expect(trends.keys, containsAll(['Bench Press', 'Squat']));
    expect(trends.keys, isNot(contains('Plank')));
    final benchPoints = trends['Bench Press']!;
    expect(benchPoints, hasLength(2));
    expect(benchPoints.map((point) => point.weight), [55.0, 62.5]);
    expect(benchPoints.map((point) => point.workoutId), [1, 2]);
    expect(benchPoints.first.date.isBefore(benchPoints.last.date), isTrue);
  });

  test('equal-time workouts sort by id and invalid weights are excluded', () {
    final trends = calculateExerciseWeightProgression([
      {
        'id': 9,
        'logged_at': '2026-12-20T10:00:00+00:00',
        'sets': [
          {'exercise_name': 'Squat', 'weight_kg': 70},
          {'exercise_name': 'Bad', 'weight_kg': double.nan},
          {'exercise_name': 'Bad', 'weight_kg': double.infinity},
          {'exercise_name': 'Bad', 'weight_kg': -10},
          {'exercise_name': 'Bodyweight', 'weight_kg': 0},
        ],
      },
      {
        'id': 3,
        'logged_at': '2026-12-20T10:00:00+00:00',
        'sets': [
          {'exercise_name': 'Squat', 'weight_kg': 80},
        ],
      },
    ]);

    final squatPoints = trends['Squat']!;
    expect(squatPoints.map((point) => point.workoutId), [3, 9]);
    expect(squatPoints.map((point) => point.weight), [80.0, 70.0]);
    expect(trends.keys, isNot(contains('Bad')));
    expect(trends.keys, isNot(contains('Bodyweight')));
    expect(calculateWeightTrendXPositions(squatPoints), [0.5, 0.5]);
  });

  test('chart positions are proportional to elapsed workout time', () {
    final points = [
      WeightPoint(DateTime(2026, 12, 1), 50),
      WeightPoint(DateTime(2026, 12, 3), 55),
      WeightPoint(DateTime(2026, 12, 9), 60),
    ];

    expect(calculateWeightTrendXPositions(points), [0, 0.25, 1]);
  });

  testWidgets('progress screen shows loading, data, and refresh states', (
    tester,
  ) async {
    var logRequests = 0;
    final api = apiWith((request) async {
      if (request.url.path == '/api/logs') {
        logRequests++;
        if (logRequests == 1) return successResponse([]);
        return successResponse([
          {
            'id': 1,
            'user_id': 3,
            'plan_session_id': null,
            'logged_at': '2026-12-20T10:00:00+00:00',
            'duration_minutes': 45,
            'notes': 'Updated',
          },
        ]);
      }
      if (request.url.path == '/api/logs/1') {
        return successResponse({
          'id': 1,
          'user_id': 3,
          'plan_session_id': null,
          'logged_at': '2026-12-20T10:00:00+00:00',
          'duration_minutes': 45,
          'notes': 'Updated',
          'sets': [
            {
              'id': 1,
              'exercise_id': 5,
              'exercise_name': 'Squat',
              'set_number': 1,
              'reps_completed': 10,
              'weight_kg': 80,
              'duration_seconds': null,
              'rpe': null,
            },
          ],
        });
      }
      return successResponse(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: ProgressScreen(api: api, token: 'test-token'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Completed workouts will appear here.'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Completed workouts will appear here.'), findsOneWidget);

    final indicator = tester.widget<RefreshIndicator>(
      find.byKey(const ValueKey('progress-refresh')),
    );
    await indicator.onRefresh();
    await tester.pumpAndSettle();
    expect(logRequests, greaterThanOrEqualTo(2));
  });

  testWidgets('short empty progress content refreshes with a drag gesture', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var logRequests = 0;
    final api = apiWith((request) async {
      if (request.url.path == '/api/logs') {
        logRequests++;
        return successResponse([]);
      }
      return successResponse(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: ProgressScreen(api: api, token: 'test-token'),
      ),
    );
    await tester.pumpAndSettle();
    expect(logRequests, 1);
    expect(find.text('Completed workouts will appear here.'), findsOneWidget);
    await tester.timedDrag(
      find.byType(ListView),
      const Offset(0, 1000),
      const Duration(seconds: 1),
    );
    await tester.pump();
    await tester.pumpAndSettle();

    expect(logRequests, 2);
  });

  testWidgets('progress screen shows a loading indicator', (tester) async {
    final completer = Completer<http.Response>();
    final api = apiWith((request) async => completer.future);

    await tester.pumpWidget(
      MaterialApp(
        home: ProgressScreen(api: api, token: 'test-token'),
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete(successResponse([]));
  });

  testWidgets('progress screen shows missing-auth and API-error states', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        key: ValueKey('missing-auth'),
        home: ProgressScreen(api: null, token: null),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Sign in to review your workout progress.'),
      findsOneWidget,
    );

    final api = apiWith((request) async {
      return http.Response(
        jsonEncode({'success': false, 'error': 'Progress unavailable.'}),
        503,
        headers: {'content-type': 'application/json'},
      );
    });
    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('api-error'),
        home: ProgressScreen(api: api, token: 'test-token'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Progress unavailable.'), findsOneWidget);
  });

  testWidgets('progress screen renders detailed metrics', (tester) async {
    final api = apiWith((request) async {
      if (request.url.path == '/api/logs') {
        return successResponse([
          {
            'id': 7,
            'user_id': 3,
            'plan_session_id': null,
            'logged_at': '2026-12-20T10:00:00+00:00',
            'duration_minutes': 35,
            'notes': 'Felt strong',
          },
        ]);
      }
      if (request.url.path == '/api/logs/7') {
        return successResponse({
          'id': 7,
          'user_id': 3,
          'plan_session_id': null,
          'logged_at': '2026-12-20T10:00:00+00:00',
          'duration_minutes': 35,
          'notes': 'Felt strong',
          'sets': [
            {
              'id': 1,
              'exercise_id': 5,
              'exercise_name': 'Bench Press',
              'set_number': 1,
              'reps_completed': 10,
              'weight_kg': 50.0,
              'duration_seconds': null,
              'rpe': null,
            },
          ],
        });
      }
      return successResponse(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: ProgressScreen(api: api, token: 'test-token'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('500 kg'), findsOneWidget);
    expect(find.text('35'), findsOneWidget);
    expect(find.text('Bench Press'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('35 minutes · Felt strong'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('35 minutes · Felt strong'), findsOneWidget);
    expect(find.text('Exercise lifting-weight progression'), findsOneWidget);
    expect(find.textContaining('does not track body weight'), findsOneWidget);
  });

  testWidgets('one failed workout detail does not break progress dashboard', (
    tester,
  ) async {
    final api = apiWith((request) async {
      if (request.url.path == '/api/logs') {
        return successResponse([
          {
            'id': 1,
            'user_id': 3,
            'plan_session_id': null,
            'logged_at': '2026-12-20T10:00:00+00:00',
            'duration_minutes': 40,
            'notes': 'Good session',
          },
          {
            'id': 2,
            'user_id': 3,
            'plan_session_id': null,
            'logged_at': '2026-12-19T10:00:00+00:00',
            'duration_minutes': 30,
            'notes': 'Detail fails',
          },
        ]);
      }
      if (request.url.path == '/api/logs/1') {
        return successResponse({
          'id': 1,
          'user_id': 3,
          'plan_session_id': null,
          'logged_at': '2026-12-20T10:00:00+00:00',
          'duration_minutes': 40,
          'notes': 'Good session',
          'sets': [
            {
              'id': 10,
              'exercise_id': 5,
              'exercise_name': 'Overhead Press',
              'set_number': 1,
              'reps_completed': 8,
              'weight_kg': 40.0,
              'duration_seconds': null,
              'rpe': null,
            },
          ],
        });
      }
      if (request.url.path == '/api/logs/2') {
        return http.Response(
          jsonEncode({'success': false, 'error': 'Temporary error'}),
          503,
          headers: {'content-type': 'application/json'},
        );
      }
      return successResponse(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: ProgressScreen(api: api, token: 'test-token'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Details could not be loaded for 1 workout.'),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('320 kg'), findsOneWidget);
    expect(find.text('70'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Overhead Press'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Overhead Press'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('30 minutes · Detail fails'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('30 minutes · Detail fails'), findsOneWidget);
  });

  testWidgets('inline sets avoid redundant detail API requests', (tester) async {
    var detailRequests = 0;
    final api = apiWith((request) async {
      if (request.url.path == '/api/logs') {
        return successResponse([
          {
            'id': 1,
            'user_id': 3,
            'plan_session_id': null,
            'logged_at': '2026-12-20T10:00:00+00:00',
            'duration_minutes': 25,
            'notes': 'Inline sets',
            'sets': [
              {
                'id': 1,
                'exercise_id': 2,
                'exercise_name': 'Barbell Row',
                'set_number': 1,
                'reps_completed': 10,
                'weight_kg': 60.0,
                'duration_seconds': null,
                'rpe': null,
              },
            ],
          },
        ]);
      }
      if (request.url.path.startsWith('/api/logs/')) {
        detailRequests++;
      }
      return successResponse(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: ProgressScreen(api: api, token: 'test-token'),
      ),
    );
    await tester.pumpAndSettle();

    expect(detailRequests, 0);
    expect(find.text('600 kg'), findsOneWidget);
    expect(find.text('Barbell Row'), findsOneWidget);
  });
}
