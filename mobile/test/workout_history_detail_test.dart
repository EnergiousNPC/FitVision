import 'dart:convert';

import 'package:fitvision/screens/progress/workout_history_detail_screen.dart';
import 'package:fitvision/screens/progress/workout_history_screen.dart';
import 'package:fitvision/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _jsonResponse(Object body, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: {'content-type': 'application/json'},
  );
}

void main() {
  testWidgets('tapping history entry opens WorkoutHistoryDetailScreen with logId', (
    WidgetTester tester,
  ) async {
    int? requestedLogId;
    final api = ApiService(
      baseUrl: 'https://fitvision.example/api',
      client: MockClient((request) async {
        if (request.url.path == '/api/logs') {
          return _jsonResponse({
            'success': true,
            'data': [
              {
                'id': 42,
                'user_id': 1,
                'plan_session_id': null,
                'logged_at': '2026-12-20T10:30:00Z',
                'duration_minutes': 50,
                'notes': 'Upper body focus',
              },
            ],
          });
        }
        if (request.url.path == '/api/logs/42') {
          requestedLogId = 42;
          return _jsonResponse({
            'success': true,
            'data': {
              'id': 42,
              'user_id': 1,
              'plan_session_id': null,
              'logged_at': '2026-12-20T10:30:00Z',
              'duration_minutes': 50,
              'notes': 'Upper body focus',
              'sets': [
                {
                  'id': 1,
                  'exercise_id': 10,
                  'custom_exercise_id': null,
                  'source': 'public',
                  'exercise_name': 'Bench Press',
                  'set_number': 1,
                  'reps_completed': 8,
                  'weight_kg': 70.0,
                  'duration_seconds': null,
                  'rpe': 8,
                },
                {
                  'id': 2,
                  'exercise_id': null,
                  'custom_exercise_id': 99,
                  'source': 'custom',
                  'exercise_name': 'Cable Lateral Raise',
                  'set_number': 1,
                  'reps_completed': 12,
                  'weight_kg': null,
                  'duration_seconds': 40,
                  'rpe': null,
                },
              ],
            },
          });
        }
        return _jsonResponse({'success': false, 'error': 'Not found'}, statusCode: 404);
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: WorkoutHistoryScreen(api: api, token: 'test-token'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    await tester.tap(find.text('Completed workout'));
    await tester.pumpAndSettle();

    expect(requestedLogId, 42);
    expect(find.byType(WorkoutHistoryDetailScreen), findsOneWidget);
    expect(find.text('Bench Press'), findsOneWidget);
    expect(find.text('Public'), findsOneWidget);
    expect(find.text('Cable Lateral Raise'), findsOneWidget);
    expect(find.text('Custom'), findsOneWidget);
    expect(find.text('8 reps · 70 kg · RPE 8'), findsOneWidget);
    expect(find.text('12 reps · 40 s'), findsOneWidget);
    expect(find.text('0 kg'), findsNothing);
    expect(find.textContaining('Save'), findsNothing);
    expect(find.textContaining('Restart'), findsNothing);
  });

  testWidgets('WorkoutHistoryDetailScreen handles empty sets safely', (
    WidgetTester tester,
  ) async {
    final api = ApiService(
      baseUrl: 'https://fitvision.example/api',
      client: MockClient((request) async {
        return _jsonResponse({
          'success': true,
          'data': {
            'id': 7,
            'user_id': 1,
            'plan_session_id': null,
            'logged_at': '2026-12-20T10:30:00Z',
            'duration_minutes': 20,
            'notes': 'Quick mobility',
            'sets': [],
          },
        });
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: WorkoutHistoryDetailScreen(logId: 7, api: api, token: 'test-token'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Duration: 20 min'), findsOneWidget);
    expect(find.text('Quick mobility'), findsOneWidget);
    expect(find.text('No recorded sets for this workout.'), findsOneWidget);
  });

  testWidgets('WorkoutHistoryDetailScreen shows error state and retries', (
    WidgetTester tester,
  ) async {
    var shouldFail = true;
    final api = ApiService(
      baseUrl: 'https://fitvision.example/api',
      client: MockClient((request) async {
        if (shouldFail) {
          return _jsonResponse(
            {'success': false, 'error': 'Unable to fetch workout.'},
            statusCode: 500,
          );
        }
        return _jsonResponse({
          'success': true,
          'data': {
            'id': 9,
            'user_id': 1,
            'plan_session_id': null,
            'logged_at': '2026-12-20T10:30:00Z',
            'duration_minutes': 30,
            'sets': [],
          },
        });
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: WorkoutHistoryDetailScreen(logId: 9, api: api, token: 'test-token'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Unable to fetch workout.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Duration: 30 min'), findsOneWidget);
    expect(find.text('No recorded sets for this workout.'), findsOneWidget);
  });

  test('ApiService.getWorkoutLog validates public, custom, and invalid sets', () async {
    Future<Map<String, dynamic>> fetchWithSet(Map<String, dynamic> setJson) async {
      final api = ApiService(
        baseUrl: 'https://fitvision.example/api',
        client: MockClient((_) async => _jsonResponse({
          'success': true,
          'data': {
            'id': 1,
            'user_id': 1,
            'plan_session_id': null,
            'logged_at': '2026-12-20T10:30:00Z',
            'duration_minutes': 30,
            'notes': null,
            'sets': [setJson],
          },
        })),
      );
      return api.getWorkoutLog('token', 1);
    }

    final validPublic = await fetchWithSet({
      'id': 1,
      'exercise_id': 5,
      'custom_exercise_id': null,
      'source': 'public',
      'exercise_name': 'Squat',
      'set_number': 1,
      'reps_completed': 5,
      'weight_kg': 100.0,
      'duration_seconds': null,
      'rpe': null,
    });
    expect(validPublic['sets'], hasLength(1));

    final validCustom = await fetchWithSet({
      'id': 2,
      'exercise_id': null,
      'custom_exercise_id': 12,
      'source': 'custom',
      'exercise_name': null,
      'set_number': 1,
      'reps_completed': null,
      'weight_kg': null,
      'duration_seconds': null,
      'rpe': null,
    });
    expect(validCustom['sets'], hasLength(1));

    for (final invalidSet in [
      {
        'id': 3,
        'exercise_id': 5,
        'custom_exercise_id': 12,
        'source': 'public',
        'exercise_name': 'Both',
        'set_number': 1,
        'reps_completed': 5,
        'weight_kg': null,
        'duration_seconds': null,
        'rpe': null,
      },
      {
        'id': 4,
        'exercise_id': null,
        'custom_exercise_id': null,
        'source': 'custom',
        'exercise_name': 'Neither',
        'set_number': 1,
        'reps_completed': 5,
        'weight_kg': null,
        'duration_seconds': null,
        'rpe': null,
      },
      {
        'id': 5,
        'exercise_id': 5,
        'custom_exercise_id': null,
        'source': 'unknown',
        'exercise_name': 'Bad source',
        'set_number': 1,
        'reps_completed': 5,
        'weight_kg': null,
        'duration_seconds': null,
        'rpe': null,
      },
    ]) {
      await expectLater(
        fetchWithSet(invalidSet),
        throwsA(isA<ApiException>()),
      );
    }
  });

  testWidgets('WorkoutHistoryDetailScreen displays resolved and fallback titles', (
    WidgetTester tester,
  ) async {
    Future<void> pumpWithTitle(String? workoutName) async {
      final api = ApiService(
        baseUrl: 'https://fitvision.example/api',
        client: MockClient((_) async => _jsonResponse({
          'success': true,
          'data': {
            'id': 10,
            'user_id': 1,
            'plan_session_id': null,
            'workout_name': workoutName,
            'logged_at': '2026-12-20T10:30:00Z',
            'duration_minutes': 25,
            'notes': null,
            'sets': [],
          },
        })),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: WorkoutHistoryDetailScreen(
            key: ValueKey(workoutName),
            logId: 10,
            api: api,
            token: 'test-token',
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await pumpWithTitle('Upper Lower · Upper Body');
    expect(find.text('Upper Lower · Upper Body'), findsOneWidget);

    await pumpWithTitle('PPL Custom · Push');
    expect(find.text('PPL Custom · Push'), findsOneWidget);

    await pumpWithTitle(null);
    expect(find.text('Workout'), findsOneWidget);
  });
}
