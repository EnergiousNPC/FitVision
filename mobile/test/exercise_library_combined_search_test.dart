import 'dart:convert';

import 'package:fitvision/screens/exercises/exercise_library_screen.dart';
import 'package:fitvision/screens/exercises/my_exercises_screen.dart';
import 'package:fitvision/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _jsonSuccess(Object? data, {int statusCode = 200}) {
  return http.Response(
    jsonEncode({'success': true, 'data': data}),
    statusCode,
    headers: {'content-type': 'application/json'},
  );
}

ApiService _mockApi(
  Future<http.Response> Function(http.Request request) handler,
) {
  return ApiService(
    baseUrl: 'http://localhost:5000/api',
    client: MockClient(handler),
  );
}

void main() {
  testWidgets(
    'ExerciseLibraryScreen searches both public and custom exercises, hides empty sections, and opens MyExerciseDetailScreen',
    (WidgetTester tester) async {
      final api = _mockApi((request) async {
        if (request.url.path == '/api/exercises/equipment') {
          return _jsonSuccess([
            {'id': 1, 'name': 'Dumbbell'},
          ]);
        }
        if (request.url.path == '/api/exercises') {
          return _jsonSuccess([
            {
              'id': 10,
              'name': 'Push-Up',
              'muscle_group': 'chest',
              'difficulty': 'beginner',
              'equipment': 'Bodyweight',
            },
          ]);
        }
        if (request.url.path == '/api/my-exercises') {
          myExercisesCalls++;
          return _jsonSuccess([
            {
              'id': 5,
              'name': 'My Push Press',
              'muscle_group': 'shoulders',
              'equipment': 'Barbell',
            },
          ]);
        }
        return _jsonSuccess(null, statusCode: 404);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExerciseLibraryScreen(api: api, token: 'token'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Both match "Push" -> both sections appear.
      await tester.enterText(
        find.widgetWithText(TextField, 'Search exercises...'),
        'Push',
      );
      await tester.pumpAndSettle();
      expect(find.text('Public Exercises'), findsOneWidget);
      expect(find.text('My Exercises'), findsNWidgets(2)); // header button + section
      expect(find.text('Push-Up'), findsOneWidget);
      expect(find.text('My Push Press'), findsOneWidget);

      // Only custom matches "Press" -> Public Exercises section is hidden.
      await tester.enterText(
        find.widgetWithText(TextField, 'Search exercises...'),
        'Press',
      );
      await tester.pumpAndSettle();
      expect(find.text('Public Exercises'), findsNothing);
      expect(find.text('My Push Press'), findsOneWidget);

      // Tapping custom result opens MyExerciseDetailScreen.
      await tester.tap(find.text('My Push Press'));
      await tester.pumpAndSettle();
      expect(find.byType(MyExerciseDetailScreen), findsOneWidget);
    },
  );

  testWidgets(
    'ExerciseLibraryScreen still shows public exercises when custom exercises fail to load',
    (WidgetTester tester) async {
      final api = _mockApi((request) async {
        if (request.url.path == '/api/exercises/equipment') {
          return _jsonSuccess([]);
        }
        if (request.url.path == '/api/exercises') {
          return _jsonSuccess([
            {
              'id': 10,
              'name': 'Goblet Squat',
              'muscle_group': 'legs',
              'difficulty': 'beginner',
              'equipment': 'Dumbbell',
            },
          ]);
        }
        if (request.url.path == '/api/my-exercises') {
          return http.Response(
            jsonEncode({'success': false, 'error': 'Custom service down'}),
            500,
            headers: {'content-type': 'application/json'},
          );
        }
        return _jsonSuccess(null, statusCode: 404);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExerciseLibraryScreen(api: api, token: 'token'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Goblet Squat'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Search exercises...'),
        'Goblet',
      );
      await tester.pumpAndSettle();
      expect(find.text('Custom service down'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    },
  );

  testWidgets(
    'Custom error and Retry remain visible with no matches and Retry only reloads custom exercises',
    (WidgetTester tester) async {
      var publicCalls = 0;
      var customCalls = 0;
      final api = _mockApi((request) async {
        if (request.url.path == '/api/exercises/equipment') {
          return _jsonSuccess([]);
        }
        if (request.url.path == '/api/exercises') {
          publicCalls++;
          return _jsonSuccess([]);
        }
        if (request.url.path == '/api/my-exercises') {
          customCalls++;
          if (customCalls == 1) {
            return http.Response(
              jsonEncode({'success': false, 'error': 'Custom timeout'}),
              500,
              headers: {'content-type': 'application/json'},
            );
          }
          return _jsonSuccess([
            {
              'id': 7,
              'name': 'Custom Kettlebell Swing',
              'muscle_group': 'legs',
            },
          ]);
        }
        return _jsonSuccess(null, statusCode: 404);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExerciseLibraryScreen(api: api, token: 'token'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(publicCalls, 1);
      expect(customCalls, 1);
      expect(find.text('Custom timeout'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(publicCalls, 1);
      expect(customCalls, 2);
      expect(find.text('Custom timeout'), findsNothing);
    },
  );

  testWidgets(
    'Public API failure still allows searching and opening custom exercises',
    (WidgetTester tester) async {
      final api = _mockApi((request) async {
        if (request.url.path == '/api/exercises/equipment' ||
            request.url.path == '/api/exercises') {
          return http.Response(
            jsonEncode({'success': false, 'error': 'Public library down'}),
            500,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path == '/api/my-exercises') {
          myExercisesCalls++;
          return _jsonSuccess([
            {
              'id': 9,
              'name': 'Custom Landmine Press',
              'muscle_group': 'shoulders',
            },
          ]);
        }
        return _jsonSuccess(null, statusCode: 404);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExerciseLibraryScreen(api: api, token: 'token'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Public library down'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Search exercises...'),
        'Landmine',
      );
      await tester.pumpAndSettle();

      expect(find.text('Custom Landmine Press'), findsOneWidget);

      await tester.tap(find.text('Custom Landmine Press'));
      await tester.pumpAndSettle();
      expect(find.byType(MyExerciseDetailScreen), findsOneWidget);
    },
  );

  testWidgets(
    'ExerciseLibraryScreen supports case-insensitive, partial, typo-tolerant search and clear-search',
    (WidgetTester tester) async {
      final api = _mockApi((request) async {
        if (request.url.path == '/api/exercises/equipment') {
          return _jsonSuccess([]);
        }
        if (request.url.path == '/api/exercises') {
          return _jsonSuccess([
            {
              'id': 10,
              'name': 'Push-Up',
              'muscle_group': 'chest',
              'difficulty': 'beginner',
              'equipment': 'Bodyweight',
            },
            {
              'id': 11,
              'name': 'Goblet Squat',
              'muscle_group': 'legs',
              'difficulty': 'beginner',
              'equipment': 'Dumbbell',
            },
          ]);
        }
        if (request.url.path == '/api/my-exercises') {
          myExercisesCalls++;
          return _jsonSuccess([
            {
              'id': 5,
              'name': 'My Push Press',
              'muscle_group': 'shoulders',
            },
          ]);
        }
        return _jsonSuccess(null, statusCode: 404);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExerciseLibraryScreen(api: api, token: 'token'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final searchField = find.widgetWithText(TextField, 'Search exercises...');

      // Case-insensitive matching
      await tester.enterText(searchField, 'PUSH');
      await tester.pumpAndSettle();
      expect(find.text('Push-Up'), findsOneWidget);
      expect(find.text('Goblet Squat'), findsNothing);

      // Partial matching
      await tester.enterText(searchField, 'push');
      await tester.pumpAndSettle();
      expect(find.text('Push-Up'), findsOneWidget);
      expect(find.text('My Push Press'), findsOneWidget);

      // Typo-tolerant matching
      await tester.enterText(searchField, 'puhs pres');
      await tester.pumpAndSettle();
      expect(find.text('My Push Press'), findsOneWidget);

      // Clear-search restores normal unsearched public exercise list
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Push-Up'), findsOneWidget);
      expect(find.text('Goblet Squat'), findsOneWidget);
      expect(find.text('Public Exercises'), findsNothing);
    },
  );

  testWidgets(
    'ExerciseLibraryScreen preserves public muscle, difficulty, and equipment filters alongside search',
    (WidgetTester tester) async {
      final api = _mockApi((request) async {
        if (request.url.path == '/api/exercises/equipment') {
          return _jsonSuccess([
            {'id': 2, 'name': 'Dumbbell'},
          ]);
        }
        if (request.url.path == '/api/exercises') {
          final muscle = request.url.queryParameters['muscle'];
          if (muscle == 'legs') {
            return _jsonSuccess([
              {
                'id': 11,
                'name': 'Goblet Squat',
                'muscle_group': 'legs',
                'difficulty': 'beginner',
                'equipment': 'Dumbbell',
              },
            ]);
          }
          return _jsonSuccess([
            {
              'id': 10,
              'name': 'Push-Up',
              'muscle_group': 'chest',
              'difficulty': 'beginner',
              'equipment': 'Bodyweight',
            },
            {
              'id': 11,
              'name': 'Goblet Squat',
              'muscle_group': 'legs',
              'difficulty': 'beginner',
              'equipment': 'Dumbbell',
            },
          ]);
        }
        if (request.url.path == '/api/my-exercises') {
          myExercisesCalls++;
          return _jsonSuccess([
            {
              'id': 5,
              'name': 'My Squat Variation',
              'muscle_group': 'legs',
            },
          ]);
        }
        return _jsonSuccess(null, statusCode: 404);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExerciseLibraryScreen(api: api, token: 'token'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Apply Muscle = Legs filter
      await tester.tap(find.text('All muscles'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Legs').last);
      await tester.pumpAndSettle();

      expect(find.text('Goblet Squat'), findsOneWidget);
      expect(find.text('Push-Up'), findsNothing);

      // Search "Squat" -> both filtered public and custom exercise appear
      await tester.enterText(
        find.widgetWithText(TextField, 'Search exercises...'),
        'Squat',
      );
      await tester.pumpAndSettle();
      expect(find.text('Goblet Squat'), findsOneWidget);
      expect(find.text('My Squat Variation'), findsOneWidget);
    },
  );

  testWidgets(
    'ExerciseLibraryScreen supports case-insensitive, partial, and typo-tolerant search and restores list on clear',
    (WidgetTester tester) async {
      final api = _mockApi((request) async {
        if (request.url.path == '/api/exercises/equipment') {
          return _jsonSuccess([]);
        }
        if (request.url.path == '/api/exercises') {
          return _jsonSuccess([
            {
              'id': 1,
              'name': 'Push-Up',
              'muscle_group': 'chest',
              'difficulty': 'beginner',
              'equipment': 'Bodyweight',
            },
            {
              'id': 2,
              'name': 'Push Press',
              'muscle_group': 'shoulders',
              'difficulty': 'intermediate',
              'equipment': 'Barbell',
            },
            {
              'id': 3,
              'name': 'Goblet Squat',
              'muscle_group': 'legs',
              'difficulty': 'beginner',
              'equipment': 'Dumbbell',
            },
          ]);
        }
        if (request.url.path == '/api/my-exercises') {
          myExercisesCalls++;
          return _jsonSuccess([
            {
              'id': 9,
              'name': 'My Push Variation',
              'muscle_group': 'chest',
              'equipment': 'Bodyweight',
            },
          ]);
        }
        return _jsonSuccess(null, statusCode: 404);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExerciseLibraryScreen(api: api, token: 'token'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Case-insensitive matching: "PUSH" matches Push-Up, Push Press, and custom exercise.
      await tester.enterText(
        find.widgetWithText(TextField, 'Search exercises...'),
        'PUSH',
      );
      await tester.pumpAndSettle();
      expect(find.text('Push-Up'), findsOneWidget);
      expect(find.text('Push Press'), findsOneWidget);
      expect(find.text('My Push Variation'), findsOneWidget);
      expect(find.text('Goblet Squat'), findsNothing);

      // 2. Partial matching: "push" matches Push-Up.
      await tester.enterText(
        find.widgetWithText(TextField, 'Search exercises...'),
        'push',
      );
      await tester.pumpAndSettle();
      expect(find.text('Push-Up'), findsOneWidget);
      expect(find.text('Goblet Squat'), findsNothing);

      // 3. Typo tolerance: "pusH pres" matches Push Press.
      await tester.enterText(
        find.widgetWithText(TextField, 'Search exercises...'),
        'pusH pres',
      );
      await tester.pumpAndSettle();
      expect(find.text('Push Press'), findsOneWidget);

      // 4. Clear-search restores the normal unsearched public exercise list.
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Push-Up'), findsOneWidget);
      expect(find.text('Push Press'), findsOneWidget);
      expect(find.text('Goblet Squat'), findsOneWidget);
      expect(find.text('Public Exercises'), findsNothing);
      expect(find.text('My Push Variation'), findsNothing);
    },
  );

  testWidgets(
    'ExerciseLibraryScreen applies difficulty and equipment filters to public exercises',
    (WidgetTester tester) async {
      final api = _mockApi((request) async {
        if (request.url.path == '/api/exercises/equipment') {
          return _jsonSuccess([
            {'id': 1, 'name': 'Dumbbell'},
            {'id': 2, 'name': 'Barbell'},
          ]);
        }
        if (request.url.path == '/api/exercises') {
          final difficulty = request.url.queryParameters['difficulty'];
          final equipmentId = request.url.queryParameters['equipment_id'];
          if (difficulty == 'intermediate' && equipmentId == '2') {
            return _jsonSuccess([
              {
                'id': 2,
                'name': 'Barbell Row',
                'muscle_group': 'back',
                'difficulty': 'intermediate',
                'equipment': 'Barbell',
              },
            ]);
          }
          if (difficulty == 'intermediate') {
            return _jsonSuccess([
              {
                'id': 2,
                'name': 'Barbell Row',
                'muscle_group': 'back',
                'difficulty': 'intermediate',
                'equipment': 'Barbell',
              },
              {
                'id': 3,
                'name': 'Dumbbell Curl',
                'muscle_group': 'arms',
                'difficulty': 'intermediate',
                'equipment': 'Dumbbell',
              },
            ]);
          }
          return _jsonSuccess([
            {
              'id': 1,
              'name': 'Push-Up',
              'muscle_group': 'chest',
              'difficulty': 'beginner',
              'equipment': 'Bodyweight',
            },
            {
              'id': 2,
              'name': 'Barbell Row',
              'muscle_group': 'back',
              'difficulty': 'intermediate',
              'equipment': 'Barbell',
            },
          ]);
        }
        if (request.url.path == '/api/my-exercises') {
          myExercisesCalls++;
          return _jsonSuccess([]);
        }
        return _jsonSuccess(null, statusCode: 404);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExerciseLibraryScreen(api: api, token: 'token'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Apply Difficulty = Intermediate
      await tester.tap(find.text('All levels'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Intermediate').last);
      await tester.pumpAndSettle();
      expect(find.text('Barbell Row'), findsOneWidget);
      expect(find.text('Dumbbell Curl'), findsOneWidget);
      expect(find.text('Push-Up'), findsNothing);

      // Apply Equipment = Barbell
      await tester.tap(find.text('All equipment'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Barbell').last);
      await tester.pumpAndSettle();
      expect(find.text('Barbell Row'), findsOneWidget);
      expect(find.text('Dumbbell Curl'), findsNothing);
    },
  );

  testWidgets(
    'ExerciseLibraryScreen shows public error banner and retry when public API fails but custom search matches',
    (WidgetTester tester) async {
      var failPublic = true;
      var myExercisesCalls = 0;
      final api = _mockApi((request) async {
        if (request.url.path == '/api/exercises/equipment') {
          return _jsonSuccess([]);
        }
        if (request.url.path == '/api/exercises') {
          if (failPublic) {
            return http.Response(
              jsonEncode({'success': false, 'error': 'Public catalogue down'}),
              500,
              headers: {'content-type': 'application/json'},
            );
          }
          return _jsonSuccess([
            {
              'id': 10,
              'name': 'Push-Up',
              'muscle_group': 'chest',
              'difficulty': 'beginner',
              'equipment': 'Bodyweight',
            },
          ]);
        }
        if (request.url.path == '/api/my-exercises') {
          myExercisesCalls++;
          return _jsonSuccess([
            {
              'id': 5,
              'name': 'My Push Press',
              'muscle_group': 'shoulders',
              'equipment': 'Barbell',
            },
          ]);
        }
        return _jsonSuccess(null, statusCode: 404);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExerciseLibraryScreen(api: api, token: 'token'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Search for "Push" -> custom result is visible AND public error/retry is visible.
      await tester.enterText(
        find.widgetWithText(TextField, 'Search exercises...'),
        'Push',
      );
      await tester.pumpAndSettle();

      expect(find.text('My Push Press'), findsOneWidget);
      expect(find.text('Public catalogue down'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);

      // Tapping Try again reloads public exercises only and clears the error.
      failPublic = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text('Public catalogue down'), findsNothing);
      expect(find.text('Push-Up'), findsOneWidget);
      expect(find.text('My Push Press'), findsOneWidget);
      expect(myExercisesCalls, 1);
    },
  );
}
