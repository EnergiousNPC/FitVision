import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:fitvision/screens/workouts/day_workout_screen.dart';
import 'package:fitvision/screens/workouts/workout_session_screen.dart';
import 'package:fitvision/services/api_service.dart';

http.Response _successResponse(Object? data) {
  return http.Response(
    jsonEncode({'success': true, 'data': data}),
    201,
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

Map<String, dynamic> _exercise({
  required int id,
  required String name,
  required String equipment,
  int? reps,
  int? durationSeconds,
}) {
  return {
    'exercise': {'id': id, 'name': name, 'equipment': equipment},
    'sets': 1,
    'reps': ?reps,
    'duration_seconds': ?durationSeconds,
  };
}

Widget _sessionScreen({
  Key? key,
  required ApiService api,
  required Map<String, dynamic> session,
}) {
  return MaterialApp(
    key: key,
    home: WorkoutSessionScreen(api: api, token: 'test-token', session: session),
  );
}

void main() {
  testWidgets('renders rep and duration exercises with bodyweight at zero kg', (
    WidgetTester tester,
  ) async {
    final api = _apiWith((_) async => _successResponse({'id': 8}));
    await tester.pumpWidget(
      _sessionScreen(
        api: api,
        session: {
          'focus': 'Full Body',
          'exercises': [
            _exercise(
              id: 3,
              name: 'Air Squat',
              equipment: 'Bodyweight',
              reps: 8,
            ),
            _exercise(
              id: 4,
              name: 'Plank',
              equipment: 'Bodyweight',
              durationSeconds: 40,
            ),
          ],
        },
      ),
    );

    expect(find.text('Complete your workout'), findsOneWidget);
    expect(find.text('Air Squat'), findsOneWidget);
    expect(find.text('Plank'), findsOneWidget);
    expect(find.byKey(const ValueKey('set-reps-0-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('set-duration-1-0')), findsOneWidget);
    final weightField = find.byKey(const ValueKey('set-weight-1-0'));
    await tester.ensureVisible(weightField);
    expect(tester.widget<TextField>(weightField).controller!.text, '0');
  });

  testWidgets('submits completed reps and duration in backend schema', (
    WidgetTester tester,
  ) async {
    http.Request? logRequest;
    final api = _apiWith((request) async {
      logRequest = request;
      return _successResponse({'id': 8});
    });

    await tester.pumpWidget(
      _sessionScreen(
        api: api,
        session: {
          'id': 22,
          'focus': 'Full Body',
          'exercises': [
            _exercise(
              id: 3,
              name: 'Air Squat',
              equipment: 'Bodyweight',
              reps: 8,
            ),
            _exercise(
              id: 4,
              name: 'Plank',
              equipment: 'Bodyweight',
              durationSeconds: 40,
            ),
          ],
        },
      ),
    );

    for (final key in ['set-complete-0-0', 'set-complete-1-0']) {
      final checkbox = find.byKey(ValueKey(key));
      await tester.ensureVisible(checkbox);
      await tester.tap(checkbox);
    }
    final durationField = find.byKey(const ValueKey('set-duration-1-0'));
    await tester.ensureVisible(durationField);
    await tester.enterText(durationField, '55');
    final finishButton = find.byKey(const ValueKey('workout-finish'));
    await tester.ensureVisible(finishButton);
    await tester.tap(finishButton);
    await tester.pumpAndSettle();

    expect(logRequest?.method, 'POST');
    expect(logRequest?.url.path, '/api/logs');
    expect(logRequest?.headers['authorization'], 'Bearer test-token');
    expect(jsonDecode(logRequest!.body), {
      'plan_session_id': 22,
      'duration_minutes': 30,
      'sets': [
        {
          'exercise_id': 3,
          'set_number': 1,
          'reps_completed': 8,
          'weight_kg': 0.0,
        },
        {
          'exercise_id': 4,
          'set_number': 1,
          'weight_kg': 0.0,
          'duration_seconds': 55,
        },
      ],
    });
  });

  testWidgets('day session starts its plan with the API service and token', (
    WidgetTester tester,
  ) async {
    http.Request? logRequest;
    final api = _apiWith((request) async {
      logRequest = request;
      return _successResponse({'id': 8});
    });

    await tester.pumpWidget(
      MaterialApp(
        home: DayWorkoutScreen(
          api: api,
          token: 'test-token',
          session: {
            'id': 22,
            'day_number': 1,
            'focus': 'Full Body',
            'exercises': [
              _exercise(
                id: 3,
                name: 'Air Squat',
                equipment: 'Bodyweight',
                reps: 8,
              ),
            ],
          },
        ),
      ),
    );
    expect(find.text('Air Squat'), findsOneWidget);
    expect(find.text('Start Workout'), findsOneWidget);
    final startButton = find.text('Start Workout');
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutSessionScreen), findsOneWidget);

    final checkbox = find.byKey(const ValueKey('set-complete-0-0'));
    await tester.ensureVisible(checkbox);
    await tester.tap(checkbox);
    final finishButton = find.byKey(const ValueKey('workout-finish'));
    await tester.scrollUntilVisible(
      finishButton,
      100,
      scrollable: find
          .descendant(
            of: find.byType(WorkoutSessionScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(finishButton);
    await tester.pumpAndSettle();

    expect(logRequest?.url.path, '/api/logs');
    expect(logRequest?.headers['authorization'], 'Bearer test-token');
    final payload = jsonDecode(logRequest!.body) as Map<String, dynamic>;
    expect(payload['plan_session_id'], 22);
    expect(payload['sets'], [
      {
        'exercise_id': 3,
        'set_number': 1,
        'reps_completed': 8,
        'weight_kg': 0.0,
      },
    ]);
    expect(find.text('Workout logged successfully.'), findsOneWidget);
  });

  testWidgets('rejects zero reps and zero duration without posting', (
    WidgetTester tester,
  ) async {
    var requests = 0;
    final api = _apiWith((_) async {
      requests++;
      return _successResponse({'id': 8});
    });

    Future<void> checkInvalidSet({
      required Map<String, dynamic> exercise,
      required String inputKey,
      required String value,
      required String expectedError,
    }) async {
      await tester.pumpWidget(
        _sessionScreen(
          key: ValueKey('test-$inputKey'),
          api: api,
          session: {
            'exercises': [exercise],
          },
        ),
      );
      final checkbox = find.byKey(const ValueKey('set-complete-0-0'));
      await tester.ensureVisible(checkbox);
      await tester.tap(checkbox);
      final input = find.byKey(ValueKey(inputKey));
      await tester.ensureVisible(input);
      await tester.enterText(input, value);
      final finishButton = find.byKey(const ValueKey('workout-finish'));
      await tester.ensureVisible(finishButton);
      await tester.tap(finishButton);
      await tester.pumpAndSettle();
      expect(find.text(expectedError), findsOneWidget);
      expect(requests, 0);
    }

    await checkInvalidSet(
      exercise: _exercise(
        id: 3,
        name: 'Air Squat',
        equipment: 'Bodyweight',
        reps: 8,
      ),
      inputKey: 'set-reps-0-0',
      value: '0',
      expectedError: 'Enter valid completed reps for Air Squat, set 1.',
    );
    await checkInvalidSet(
      exercise: _exercise(
        id: 4,
        name: 'Plank',
        equipment: 'Bodyweight',
        durationSeconds: 40,
      ),
      inputKey: 'set-duration-0-0',
      value: '0',
      expectedError: 'Enter a valid completed duration for Plank, set 1.',
    );
  });

  testWidgets('shows API errors and keeps the workout form open', (
    WidgetTester tester,
  ) async {
    final api = _apiWith(
      (_) async => http.Response(
        jsonEncode({
          'success': false,
          'error': 'Workout logging is temporarily unavailable.',
        }),
        503,
        headers: {'content-type': 'application/json'},
      ),
    );
    await tester.pumpWidget(
      _sessionScreen(
        api: api,
        session: {
          'exercises': [
            _exercise(
              id: 3,
              name: 'Air Squat',
              equipment: 'Bodyweight',
              reps: 8,
            ),
          ],
        },
      ),
    );
    final checkbox = find.byKey(const ValueKey('set-complete-0-0'));
    await tester.ensureVisible(checkbox);
    await tester.tap(checkbox);
    final finishButton = find.byKey(const ValueKey('workout-finish'));
    await tester.scrollUntilVisible(
      finishButton,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(finishButton);
    await tester.pumpAndSettle();

    expect(
      find.text('Workout logging is temporarily unavailable.'),
      findsOneWidget,
    );
    expect(find.byType(WorkoutSessionScreen), findsOneWidget);
  });
}
