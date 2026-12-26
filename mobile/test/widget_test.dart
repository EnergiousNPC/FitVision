import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fitvision/main.dart';
import 'package:fitvision/screens/auth/login_screen.dart';
import 'package:fitvision/screens/exercises/exercise_detail_screen.dart';
import 'package:fitvision/screens/home/home_screen.dart';
import 'package:fitvision/screens/profile/fitness_profile_screen.dart';
import 'package:fitvision/screens/progress/workout_history_screen.dart';
import 'package:fitvision/screens/progress/progress_screen.dart';
import 'package:fitvision/screens/workouts/day_workout_screen.dart';
import 'package:fitvision/screens/workouts/workout_session_screen.dart';
import 'package:fitvision/services/api_service.dart';

http.Response _successResponse(Object? data, {int statusCode = 200}) {
  return http.Response(
    jsonEncode({'success': true, 'data': data}),
    statusCode,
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

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('login screen is the app entry point', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(MyApp());

    expect(find.text('BUILD A STRONGER YOU.'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
  });

  testWidgets('login screen adapts to a narrow viewport', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(MyApp());

    expect(find.text('BUILD A STRONGER YOU.'), findsOneWidget);
    expect(find.text('LOG IN'), findsOneWidget);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('login form validates required fields', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(MyApp());
    await tester.ensureVisible(find.text('LOG IN'));
    await tester.tap(find.text('LOG IN'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your email address.'), findsOneWidget);
    expect(find.text('Enter a password.'), findsOneWidget);
  });

  testWidgets('valid login opens the home dashboard', (
    WidgetTester tester,
  ) async {
    final api = _apiWith((request) async {
      if (request.url.path == '/api/auth/login') {
        return _successResponse({
          'user': {'username': 'Alex'},
          'access_token': 'test-token',
        });
      }
      if (request.url.path == '/api/plans') {
        return _successResponse([]);
      }
      return _successResponse(null, statusCode: 404);
    });
    await tester.pumpWidget(MyApp(api: api));
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'alex@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    await tester.ensureVisible(find.text('LOG IN'));
    await tester.tap(find.text('LOG IN'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Good to see you, Alex'), findsOneWidget);
    expect(find.text('No workout plan yet'), findsOneWidget);
    expect(
      find.text(
        'Workout history and session totals are available in Progress.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('dashboard fits a narrow viewport', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Good to see you, Alex'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('dashboard bottom navigation opens the exercises placeholder', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byIcon(Icons.sports_gymnastics_outlined),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Exercise Library'), findsOneWidget);
    expect(
      find.text('Sign in to access the exercise library.'),
      findsOneWidget,
    );
  });

  testWidgets('profile tab opens the fitness profile screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profile'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(FitnessProfileScreen), findsOneWidget);
    expect(find.text('Fitness profile'), findsOneWidget);
    expect(find.text('Available equipment'), findsOneWidget);
  });

  testWidgets('profile button opens fitness profile screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profile'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(FitnessProfileScreen), findsOneWidget);
  });

  testWidgets('fitness profile validates height and weight', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: FitnessProfileScreen()));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save profile'));
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid height.'), findsOneWidget);
    expect(find.text('Enter a valid weight.'), findsOneWidget);
  });

  testWidgets('fitness profile fits a narrow viewport', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(const MaterialApp(home: FitnessProfileScreen()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Fitness profile'), findsOneWidget);
    expect(find.text('Save profile'), findsOneWidget);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('fitness profile only offers supported equipment', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: FitnessProfileScreen()));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilterChip, 'Gym Machines'), findsNothing);
    expect(find.widgetWithText(FilterChip, 'Dumbbells'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Barbell'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Resistance Bands'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Pull-up Bar'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Bench'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Kettlebell'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Cable Machine'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Treadmill'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'No Equipment'), findsOneWidget);
  });

  testWidgets('fitness profile saves valid local form values', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: FitnessProfileScreen()));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '175');
    await tester.enterText(fields.at(1), '72');
    await tester.ensureVisible(find.text('Save profile'));
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();

    expect(find.text('Fitness profile saved on this device.'), findsOneWidget);
  });

  testWidgets('fitness profile syncs saved values and equipment IDs', (
    WidgetTester tester,
  ) async {
    Map<String, dynamic>? syncedProfile;
    var syncedEquipmentIds = <int>[];
    final api = _apiWith((request) async {
      if (request.method == 'GET' && request.url.path == '/api/profile') {
        return _successResponse({
          'id': 1,
          'user_id': 1,
          'height_cm': null,
          'weight_kg': null,
          'goal': null,
          'experience_level': null,
          'days_per_week': null,
          'session_duration_minutes': null,
          'updated_at': null,
          'equipment': [],
        });
      }
      if (request.method == 'GET' &&
          request.url.path == '/api/exercises/equipment') {
        return _successResponse([
          {'id': 4, 'name': 'Dumbbell'},
        ]);
      }
      if (request.method == 'PUT' &&
          request.url.path == '/api/profile/equipment') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        syncedEquipmentIds = List<int>.from(body['equipment_ids'] as List);
        return _successResponse([]);
      }
      if (request.method == 'PUT' && request.url.path == '/api/profile') {
        syncedProfile = jsonDecode(request.body) as Map<String, dynamic>;
        return _successResponse(syncedProfile);
      }
      return _successResponse(null, statusCode: 404);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: FitnessProfileScreen(api: api, token: 'test-token'),
      ),
    );
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '175');
    await tester.enterText(fields.at(1), '72');
    await tester.ensureVisible(find.widgetWithText(FilterChip, 'Dumbbells'));
    await tester.tap(find.widgetWithText(FilterChip, 'Dumbbells'));
    await tester.ensureVisible(find.text('Save profile'));
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();

    expect(syncedEquipmentIds, [4]);
    expect(syncedProfile, {
      'height_cm': 175.0,
      'weight_kg': 72.0,
      'goal': 'build_muscle',
      'experience_level': 'beginner',
      'days_per_week': 3,
      'session_duration_minutes': 45,
    });
    expect(
      find.text('Fitness profile saved and synced to your account.'),
      findsOneWidget,
    );
  });

  testWidgets('saved profile values remain when returning from another tab', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profile'),
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '168');
    await tester.enterText(fields.at(1), '64');

    await tester.tap(find.byType(DropdownButtonFormField<String>).at(0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fat Loss').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<String>).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Advanced').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.widgetWithText(FilterChip, 'Dumbbells'));
    await tester.tap(find.widgetWithText(FilterChip, 'Dumbbells'));
    await tester.ensureVisible(find.widgetWithText(FilterChip, 'Barbell'));
    await tester.tap(find.widgetWithText(FilterChip, 'Barbell'));
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, '5'));
    await tester.tap(find.widgetWithText(ChoiceChip, '5'));
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, '60 min'));
    await tester.tap(find.widgetWithText(ChoiceChip, '60 min'));
    await tester.ensureVisible(find.text('Save profile'));
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();

    expect(find.text('Fitness profile saved on this device.'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profile'),
      ),
    );
    await tester.pumpAndSettle();

    final reopenedFields = find.byType(TextFormField);
    expect(
      tester.widget<TextFormField>(reopenedFields.at(0)).controller!.text,
      '168',
    );
    expect(
      tester.widget<TextFormField>(reopenedFields.at(1)).controller!.text,
      '64',
    );
    expect(find.text('Fat Loss'), findsOneWidget);
    expect(find.text('Advanced'), findsOneWidget);
    expect(
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, 'Dumbbells'))
          .selected,
      isTrue,
    );
    expect(
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, 'Barbell'))
          .selected,
      isTrue,
    );
    expect(
      tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '5')).selected,
      isTrue,
    );
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '60 min'))
          .selected,
      isTrue,
    );
  });

  testWidgets('login password can be shown and hidden', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(MyApp());

    final passwordField = find.byType(TextField).last;
    expect(tester.widget<TextField>(passwordField).obscureText, isTrue);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(tester.widget<TextField>(passwordField).obscureText, isFalse);

    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(tester.widget<TextField>(passwordField).obscureText, isTrue);
  });

  testWidgets('user can navigate to and validate registration', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(MyApp());
    await tester.ensureVisible(find.text('Sign up'));
    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();

    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Confirm password'), findsOneWidget);

    await tester.ensureVisible(find.text('Create account').last);
    await tester.tap(find.text('Create account').last);
    await tester.pumpAndSettle();

    expect(find.text('Enter your full name.'), findsOneWidget);
    expect(find.text('Enter your email address.'), findsOneWidget);
    expect(find.text('Enter a password.'), findsOneWidget);
    expect(find.text('Confirm your password.'), findsOneWidget);
  });

  testWidgets('registration requires matching passwords', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(MyApp());
    await tester.ensureVisible(find.text('Sign up'));
    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Taylor Runner');
    await tester.enterText(fields.at(1), 'taylor@example.com');
    await tester.enterText(fields.at(2), 'password123');
    await tester.enterText(fields.at(3), 'different123');
    await tester.ensureVisible(find.text('Create account').last);
    await tester.tap(find.text('Create account').last);
    await tester.pumpAndSettle();

    expect(find.text('Passwords do not match.'), findsOneWidget);
  });

  testWidgets('weekly schedule opens day details and starts its workout', (
    WidgetTester tester,
  ) async {
    final api = _apiWith((request) async {
      if (request.url.path == '/api/plans') {
        return _successResponse([]);
      }
      if (request.url.path == '/api/plans/generate') {
        return _successResponse({
          'id': 12,
          'name': 'Beginner General Fitness Plan',
          'sessions': [
            {
              'id': 22,
              'day_number': 1,
              'focus': 'Full Body',
              'exercises': [
                {
                  'exercise': {
                    'id': 3,
                    'name': 'Bodyweight Squat',
                    'equipment': 'Bodyweight',
                  },
                  'sets': 3,
                  'reps': 12,
                },
              ],
            },
          ],
        });
      }
      return _successResponse(null, statusCode: 404);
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
    await tester.tap(find.text('Generate a New Plan'));
    await tester.pumpAndSettle();

    expect(find.text('Beginner General Fitness Plan'), findsOneWidget);
    expect(find.text('Weekly workout schedule'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('schedule-day-1')));
    await tester.pumpAndSettle();
    expect(find.text('Beginner General Fitness Plan'), findsNWidgets(2));
    expect(find.text('Full Body'), findsOneWidget);
    expect(find.text('Bodyweight Squat'), findsOneWidget);
    expect(find.text('3 sets x 12 reps'), findsOneWidget);
    final startWorkout = find.text('Start Workout').first;
    await tester.ensureVisible(startWorkout);
    await tester.tap(startWorkout);
    await tester.pumpAndSettle();
    expect(find.byType(DayWorkoutScreen), findsOneWidget);
    expect(find.text('Full Body'), findsOneWidget);

    await tester.ensureVisible(find.text('Bodyweight Squat'));
    await tester.tap(find.text('Bodyweight Squat'));
    await tester.pumpAndSettle();
    expect(find.byType(ExerciseDetailScreen), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Start Workout'));
    await tester.tap(find.text('Start Workout'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutSessionScreen), findsOneWidget);
  });

  testWidgets('completed workout sends per-set values to the log API', (
    WidgetTester tester,
  ) async {
    http.Request? logRequest;
    final api = _apiWith((request) async {
      if (request.method == 'POST' && request.url.path == '/api/logs') {
        logRequest = request;
        return _successResponse({'id': 8});
      }
      return _successResponse(null, statusCode: 404);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () {
                  Navigator.of(context).push<bool>(
                    MaterialPageRoute<bool>(
                      builder: (context) => WorkoutSessionScreen(
                        api: api,
                        token: 'test-token',
                        session: {
                          'id': 22,
                          'focus': 'Full Body',
                          'exercises': [
                            {
                              'exercise': {
                                'id': 3,
                                'name': 'Squat',
                                'equipment': 'Barbell',
                              },
                              'sets': 2,
                              'reps': 12,
                            },
                            {
                              'exercise': {
                                'id': 4,
                                'name': 'Plank',
                                'equipment': 'Bodyweight',
                              },
                              'sets': 1,
                              'duration_seconds': 40,
                            },
                          ],
                        },
                      ),
                    ),
                  );
                },
                child: const Text('Open workout'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open workout'));
    await tester.pumpAndSettle();
    expect(find.text('Complete your workout'), findsOneWidget);

    Future<void> enterField(String key, String value) async {
      final field = find.byKey(ValueKey(key));
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
    }

    Future<void> completeSet(String key) async {
      final checkbox = find.byKey(ValueKey(key));
      await tester.scrollUntilVisible(
        checkbox,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(checkbox);
    }

    await completeSet('set-complete-0-0');
    await enterField('set-reps-0-0', '10');
    await enterField('set-weight-0-0', '20.5');
    await enterField('set-reps-0-1', '8');
    await enterField('set-weight-0-1', '22');

    await completeSet('set-complete-0-1');
    final timedSet = find.byKey(const ValueKey('set-complete-1-0'));
    await tester.scrollUntilVisible(
      timedSet,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await completeSet('set-complete-1-0');

    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('set-weight-1-0')))
          .controller!
          .text,
      '0',
    );
    await enterField('set-duration-1-0', '55');
    await enterField('workout-duration-minutes', '42');
    await enterField('workout-notes', 'Felt strong');

    final finishButton = find.byKey(const ValueKey('workout-finish'));
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      finishButton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(finishButton);
    await tester.pumpAndSettle();

    expect(logRequest?.url.path, '/api/logs');
    expect(logRequest?.headers['authorization'], 'Bearer test-token');
    final payload = jsonDecode(logRequest!.body) as Map<String, dynamic>;
    expect(payload['plan_session_id'], 22);
    expect(payload['duration_minutes'], 42);
    expect(payload['notes'], 'Felt strong');
    expect(payload['sets'], [
      {
        'exercise_id': 3,
        'set_number': 1,
        'reps_completed': 10,
        'weight_kg': 20.5,
      },
      {
        'exercise_id': 3,
        'set_number': 2,
        'reps_completed': 8,
        'weight_kg': 22.0,
      },
      {
        'exercise_id': 4,
        'set_number': 1,
        'weight_kg': 0.0,
        'duration_seconds': 55,
      },
    ]);
  });

  testWidgets('completed sets reject missing per-set data', (
    WidgetTester tester,
  ) async {
    Future<void> expectRejectedSet({
      required Map<String, dynamic> exercise,
      required String? reps,
      required String weight,
      String? duration,
      required String expectedError,
    }) async {
      var logRequests = 0;
      final api = _apiWith((request) async {
        if (request.method == 'POST' && request.url.path == '/api/logs') {
          logRequests++;
        }
        return _successResponse({'id': 8});
      });

      await tester.pumpWidget(
        MaterialApp(
          home: WorkoutSessionScreen(
            key: ValueKey(expectedError),
            api: api,
            token: 'test-token',
            session: {
              'exercises': [exercise],
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final checkbox = find.byKey(const ValueKey('set-complete-0-0'));
      await tester.ensureVisible(checkbox);
      await tester.tap(checkbox);

      final hasReps = exercise.containsKey('reps');
      if (hasReps) {
        final repsField = find.byKey(const ValueKey('set-reps-0-0'));
        await tester.ensureVisible(repsField);
        await tester.enterText(repsField, reps ?? '');
      }

      final weightField = find.byKey(const ValueKey('set-weight-0-0'));
      await tester.ensureVisible(weightField);
      await tester.enterText(weightField, weight);

      if (!hasReps && duration != null) {
        final durationField = find.byKey(const ValueKey('set-duration-0-0'));
        await tester.ensureVisible(durationField);
        await tester.enterText(durationField, duration);
      }
      final finishButton = find.byKey(const ValueKey('workout-finish'));
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        finishButton,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(finishButton);
      await tester.pumpAndSettle();

      expect(find.text(expectedError), findsOneWidget);
      expect(logRequests, 0);
    }

    await expectRejectedSet(
      exercise: {
        'exercise': {'id': 3, 'name': 'Squat'},
        'sets': 1,
        'reps': 12,
      },
      reps: '0',
      weight: '20',
      expectedError: 'Enter valid completed reps for Squat, set 1.',
    );
    await expectRejectedSet(
      exercise: {
        'exercise': {'id': 3, 'name': 'Squat'},
        'sets': 1,
        'reps': 12,
      },
      reps: '10',
      weight: '',
      expectedError: 'Enter a valid weight for Squat, set 1.',
    );
    await expectRejectedSet(
      exercise: {
        'exercise': {'id': 4, 'name': 'Plank'},
        'sets': 1,
        'duration_seconds': 40,
      },
      reps: null,
      weight: '0',
      duration: '0',
      expectedError: 'Enter a valid completed duration for Plank, set 1.',
    );
  });

  testWidgets('workout API failures stay visible on the session screen', (
    WidgetTester tester,
  ) async {
    final api = _apiWith((request) async {
      if (request.method == 'POST' && request.url.path == '/api/logs') {
        return http.Response(
          jsonEncode({
            'success': false,
            'error': 'Workout logging is temporarily unavailable.',
          }),
          503,
          headers: {'content-type': 'application/json'},
        );
      }
      return _successResponse(null, statusCode: 404);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: WorkoutSessionScreen(
          api: api,
          token: 'test-token',
          session: {
            'id': 22,
            'focus': 'Full Body',
            'exercises': [
              {
                'exercise': {'id': 3, 'name': 'Squat', 'equipment': 'Barbell'},
                'sets': 1,
                'reps': 10,
              },
            ],
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('set-complete-0-0')));
    await tester.enterText(find.byKey(const ValueKey('set-weight-0-0')), '20');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final finishButton = find.byKey(const ValueKey('workout-finish'));
    await tester.scrollUntilVisible(
      finishButton,
      200,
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

  testWidgets('progress screen summarizes saved workout logs', (
    WidgetTester tester,
  ) async {
    final loggedAt = DateTime.now().toIso8601String();
    final api = _apiWith((request) async {
      if (request.method == 'GET' && request.url.path == '/api/logs') {
        return _successResponse([
          {
            'id': 1,
            'user_id': 3,
            'plan_session_id': null,
            'logged_at': loggedAt,
            'duration_minutes': 35,
            'notes': 'Felt strong',
          },
        ]);
      }
      if (request.method == 'GET' && request.url.path == '/api/logs/1') {
        return _successResponse({
          'id': 1,
          'user_id': 3,
          'plan_session_id': null,
          'logged_at': loggedAt,
          'duration_minutes': 35,
          'notes': 'Felt strong',
          'sets': [],
        });
      }
      return _successResponse(null, statusCode: 404);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: ProgressScreen(api: api, token: 'test-token'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Your progress'), findsOneWidget);
    expect(find.text('35'), findsOneWidget);
    expect(find.text('1'), findsNWidgets(2));
    await tester.scrollUntilVisible(
      find.textContaining('Felt strong'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Felt strong'), findsOneWidget);
  });

  test('exercise API applies filters and parses exercise records', () async {
    http.Request? capturedRequest;
    final api = _apiWith((request) async {
      capturedRequest = request;
      return _successResponse([
        {
          'id': 7,
          'name': 'Push-Up',
          'muscle_group': 'chest',
          'difficulty': 'beginner',
          'equipment': 'Bodyweight',
          'equipment_id': null,
          'instructions': 'Brace your core,Lower your chest,Push up',
          'description': 'A bodyweight press.',
        },
      ]);
    });

    final exercises = await api.getExercises(
      'test-token',
      muscle: 'chest',
      difficulty: 'beginner',
      equipmentId: 0,
    );

    expect(capturedRequest?.url.queryParameters, {
      'muscle': 'chest',
      'difficulty': 'beginner',
      'equipment_id': '0',
    });
    expect(exercises.single.name, 'Push-Up');
    expect(exercises.single.muscleGroup, 'chest');
    expect(exercises.single.equipment, 'Bodyweight');
  });

  test('equipment syncing maps only explicit catalogue names', () async {
    var sentEquipmentIds = <int>[];
    final api = _apiWith((request) async {
      if (request.method == 'GET' &&
          request.url.path == '/api/exercises/equipment') {
        return _successResponse([
          {'id': 4, 'name': 'Dumbbell'},
          {'id': 9, 'name': 'Cable Machine'},
        ]);
      }
      if (request.method == 'PUT' &&
          request.url.path == '/api/profile/equipment') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        sentEquipmentIds = List<int>.from(body['equipment_ids'] as List);
        return _successResponse([]);
      }
      return _successResponse({});
    });

    await api.saveFitnessProfile(
      token: 'test-token',
      profile: const {'goal': 'build_muscle'},
      equipmentLabels: const ['Dumbbells', 'No Equipment'],
    );

    expect(sentEquipmentIds, [4]);
  });

  test('Gym Machines is not guessed to mean Cable Machine', () async {
    var updateRequests = 0;
    final api = _apiWith((request) async {
      if (request.url.path == '/api/exercises/equipment') {
        return _successResponse([
          {'id': 9, 'name': 'Cable Machine'},
        ]);
      }
      updateRequests++;
      return _successResponse({});
    });

    await expectLater(
      api.saveFitnessProfile(
        token: 'test-token',
        profile: const {'goal': 'maintain'},
        equipmentLabels: const ['Gym Machines'],
      ),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          contains('Gym Machines'),
        ),
      ),
    );

    expect(updateRequests, 0);
  });

  testWidgets(
    'profile screen reports a partial sync when profile request fails',
    (WidgetTester tester) async {
      final requestPaths = <String>[];
      final api = _apiWith((request) async {
        requestPaths.add(request.url.path);
        if (request.method == 'GET' && request.url.path == '/api/profile') {
          return _successResponse({
            'id': 1,
            'user_id': 1,
            'height_cm': null,
            'weight_kg': null,
            'goal': null,
            'experience_level': null,
            'days_per_week': null,
            'session_duration_minutes': null,
            'updated_at': null,
            'equipment': [],
          });
        }
        if (request.method == 'GET' &&
            request.url.path == '/api/exercises/equipment') {
          return _successResponse([
            {'id': 4, 'name': 'Dumbbell'},
          ]);
        }
        if (request.method == 'PUT' &&
            request.url.path == '/api/profile/equipment') {
          return _successResponse([]);
        }
        if (request.method == 'PUT' && request.url.path == '/api/profile') {
          return http.Response(
            jsonEncode({'success': false, 'error': 'Profile update failed.'}),
            400,
            headers: {'content-type': 'application/json'},
          );
        }
        return _successResponse(null, statusCode: 404);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: FitnessProfileScreen(api: api, token: 'test-token'),
        ),
      );
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '175');
      await tester.enterText(fields.at(1), '72');
      await tester.ensureVisible(find.widgetWithText(FilterChip, 'Dumbbells'));
      await tester.tap(find.widgetWithText(FilterChip, 'Dumbbells'));
      await tester.ensureVisible(find.text('Save profile'));
      await tester.tap(find.text('Save profile'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Equipment was saved to your account'),
        findsOneWidget,
      );
      expect(find.textContaining('partially synchronized'), findsOneWidget);
      expect(find.textContaining('Profile update failed.'), findsOneWidget);

      expect(requestPaths, [
        '/api/profile',
        '/api/exercises/equipment',
        '/api/exercises/equipment',
        '/api/profile/equipment',
        '/api/profile',
      ]);
    },
  );

  testWidgets('Google Sign-In sends id_token and opens HomeScreen', (
    WidgetTester tester,
  ) async {
    String? sentIdToken;
    final api = _apiWith((request) async {
      if (request.url.path == '/api/auth/google') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        sentIdToken = body['id_token'] as String?;
        return _successResponse({
          'user': {'username': 'GoogleAlex'},
          'access_token': 'google-jwt-token',
        });
      }
      if (request.url.path == '/api/plans') {
        return _successResponse([]);
      }
      return _successResponse(null, statusCode: 404);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          api: api,
          googleIdTokenProvider: () async => 'mock-google-id-token',
        ),
      ),
    );

    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    expect(sentIdToken, 'mock-google-id-token');
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Good to see you, GoogleAlex'), findsOneWidget);
  });

  testWidgets('Google Sign-In shows error when id_token is missing', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          api: _apiWith((_) async => _successResponse(null, statusCode: 404)),
          googleIdTokenProvider: () async => null,
        ),
      ),
    );

    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    expect(
      find.text('Google Sign-In did not return an ID token.'),
      findsOneWidget,
    );
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('Google Sign-In cancellation stays on LoginScreen silently', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          api: _apiWith((_) async => _successResponse(null, statusCode: 404)),
          googleIdTokenProvider: () async {
            throw const GoogleSignInException(
              code: GoogleSignInExceptionCode.canceled,
            );
          },
        ),
      ),
    );

    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets(
    'back from another tab returns to Home before showing exit dialog',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Workouts'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Weekly workout schedule'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Good to see you, Alex'), findsOneWidget);
      expect(find.text('Exit FitVision?'), findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Exit FitVision?'), findsOneWidget);
      expect(
        find.text('Are you sure you want to exit the app?'),
        findsOneWidget,
      );
    },
  );

  testWidgets('exit dialog Stay keeps app open and Exit pops navigator', (
    WidgetTester tester,
  ) async {
    var systemPopped = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'SystemNavigator.pop') {
            systemPopped = true;
          }
          return null;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Exit FitVision?'), findsOneWidget);

    await tester.tap(find.text('Stay'));
    await tester.pumpAndSettle();
    expect(find.text('Exit FitVision?'), findsNothing);
    expect(systemPopped, isFalse);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('Exit FitVision?'), findsNothing);
    expect(systemPopped, isFalse);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exit'));
    await tester.pumpAndSettle();
    expect(systemPopped, isTrue);
  });

  testWidgets('WorkoutHistoryScreen displays completed workouts', (
    WidgetTester tester,
  ) async {
    final api = _apiWith((request) async {
      if (request.url.path == '/api/logs') {
        return _successResponse([
          {
            'id': 1,
            'user_id': 7,
            'plan_session_id': 3,
            'logged_at': '2026-12-18T10:30:00Z',
            'duration_minutes': 40,
            'notes': 'Felt strong',
          },
        ]);
      }
      return _successResponse(null, statusCode: 404);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: WorkoutHistoryScreen(api: api, token: 'test-token'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Completed workout'), findsOneWidget);
    expect(find.text('Dec 18, 2026'), findsOneWidget);
    expect(find.text('40 min'), findsOneWidget);
    expect(find.text('Upper Body Strength'), findsNothing);
    expect(find.textContaining('exercise'), findsNothing);
  });

  testWidgets('WorkoutHistoryScreen shows empty state when no logs exist', (
    WidgetTester tester,
  ) async {
    final api = _apiWith((request) async {
      if (request.url.path == '/api/logs') {
        return _successResponse([]);
      }
      return _successResponse(null, statusCode: 404);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: WorkoutHistoryScreen(api: api, token: 'test-token'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No completed workouts yet'), findsOneWidget);
  });

  testWidgets(
    'WorkoutHistoryScreen handles null and missing optional log fields',
    (WidgetTester tester) async {
      final api = _apiWith((request) async {
        if (request.url.path == '/api/logs') {
          return _successResponse([
            {
              'id': 3,
              'user_id': 7,
              'plan_session_id': null,
              'logged_at': null,
              'duration_minutes': null,
              'notes': null,
            },
            {'id': 4, 'user_id': 7, 'plan_session_id': null},
          ]);
        }
        return _successResponse(null, statusCode: 404);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: WorkoutHistoryScreen(api: api, token: 'test-token'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Completed workout'), findsNWidgets(2));
      expect(find.byIcon(Icons.schedule_rounded), findsNothing);
      expect(find.textContaining('Dec '), findsNothing);
      expect(find.textContaining('min'), findsNothing);
    },
  );

  testWidgets('WorkoutHistoryScreen shows error state and retries', (
    WidgetTester tester,
  ) async {
    var attempts = 0;
    final api = _apiWith((request) async {
      attempts++;
      if (attempts == 1) {
        return http.Response(
          jsonEncode({'success': false, 'error': 'Could not load logs.'}),
          500,
          headers: {'content-type': 'application/json'},
        );
      }
      return _successResponse([
        {
          'id': 2,
          'user_id': 7,
          'plan_session_id': null,
          'logged_at': '2026-12-19T08:00:00Z',
          'duration_minutes': 35,
          'notes': null,
        },
      ]);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: WorkoutHistoryScreen(api: api, token: 'test-token'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load logs.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Completed workout'), findsOneWidget);
    expect(find.text('Dec 19, 2026'), findsOneWidget);
    expect(find.text('35 min'), findsOneWidget);
  });

  testWidgets('Workout History dashboard shortcuts open WorkoutHistoryScreen', (
    WidgetTester tester,
  ) async {
    final api = _apiWith((request) async {
      if (request.url.path == '/api/plans') {
        return _successResponse([]);
      }
      if (request.url.path == '/api/logs') {
        return _successResponse([]);
      }
      return _successResponse(null, statusCode: 404);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(api: api, token: 'test-token'),
      ),
    );
    await tester.pumpAndSettle();

    final historyShortcut = find.descendant(
      of: find.byType(GridView),
      matching: find.text('Workout History'),
    );
    final historyAction = find.widgetWithText(TextButton, 'Workout History');
    expect(find.text('Workout History'), findsNWidgets(2));
    expect(
      find.descendant(
        of: find.byType(GridView),
        matching: find.text('Progress'),
      ),
      findsNothing,
    );

    await tester.ensureVisible(historyShortcut);
    await tester.tap(historyShortcut);
    await tester.pumpAndSettle();

    expect(find.byType(WorkoutHistoryScreen), findsOneWidget);
    expect(find.text('Workout history'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(historyAction);
    await tester.tap(historyAction);
    await tester.pumpAndSettle();

    expect(find.byType(WorkoutHistoryScreen), findsOneWidget);
  });

  testWidgets('Progress bottom navigation opens the progress dashboard', (
    WidgetTester tester,
  ) async {
    final api = _apiWith((request) async {
      if (request.url.path == '/api/plans' || request.url.path == '/api/logs') {
        return _successResponse([]);
      }
      return _successResponse(null, statusCode: 404);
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
        matching: find.text('Progress'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ProgressScreen), findsOneWidget);
    expect(find.text('Your progress'), findsOneWidget);
  });

  testWidgets(
    'weekly schedule passes selected week date for start eligibility',
    (WidgetTester tester) async {
      final todayWeekday = DateTime.now().weekday;
      final api = _apiWith((request) async {
        if (request.url.path == '/api/plans') {
          return _successResponse([
            {'id': 12},
          ]);
        }
        if (request.url.path == '/api/plans/12') {
          return _successResponse({
            'id': 12,
            'name': 'Recurring Plan',
            'sessions': [
              {
                'id': 99,
                'day_number': todayWeekday,
                'focus': 'Full Body',
                'exercises': [
                  {
                    'exercise': {'id': 1, 'name': 'Squat'},
                    'sets': 3,
                    'reps': 10,
                  },
                ],
              },
            ],
          });
        }
        if (request.url.path == '/api/logs') {
          return _successResponse([]);
        }
        if (request.url.path == '/api/custom-plans') {
          return _successResponse([]);
        }
        return _successResponse(null, statusCode: 404);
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

      // Navigate to next week -> future date must be blocked.
      await tester.tap(find.byTooltip('Next week'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Start Workout'));
      await tester.tap(find.text('Start Workout'));
      await tester.pumpAndSettle();
      expect(find.text('Scheduled for later'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      // Navigate back to current week -> today is eligible.
      await tester.tap(find.byTooltip('Previous week'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Start Workout'));
      await tester.tap(find.text('Start Workout'));
      await tester.pumpAndSettle();
      expect(find.text('Start Workout'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      // Navigate to previous week -> past date is eligible.
      await tester.tap(find.byTooltip('Previous week'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Start Workout'));
      await tester.tap(find.text('Start Workout'));
      await tester.pumpAndSettle();
      expect(find.text('Start Workout'), findsOneWidget);
    },
  );

  testWidgets(
    'weekly schedule blocks already-completed workout on matching date',
    (WidgetTester tester) async {
      final now = DateTime.now();
      final todayIso = now.toIso8601String();
      final api = _apiWith((request) async {
        if (request.url.path == '/api/plans') {
          return _successResponse([
            {'id': 12},
          ]);
        }
        if (request.url.path == '/api/plans/12') {
          return _successResponse({
            'id': 12,
            'name': 'Recurring Plan',
            'sessions': [
              {
                'id': 99,
                'day_number': now.weekday,
                'focus': 'Full Body',
                'exercises': [
                  {
                    'exercise': {'id': 1, 'name': 'Squat'},
                    'sets': 3,
                    'reps': 10,
                  },
                ],
              },
            ],
          });
        }
        if (request.url.path == '/api/logs') {
          return _successResponse([
            {
              'id': 501,
              'user_id': 1,
              'plan_session_id': 99,
              'logged_at': todayIso,
              'duration_minutes': 30,
              'sets': [],
            },
          ]);
        }
        if (request.url.path == '/api/custom-plans') {
          return _successResponse([]);
        }
        return _successResponse(null, statusCode: 404);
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

      await tester.ensureVisible(find.text('Start Workout'));
      await tester.tap(find.text('Start Workout'));
      await tester.pumpAndSettle();

      expect(find.text('Completed'), findsOneWidget);
      expect(
        find.text('This workout has already been completed.'),
        findsOneWidget,
      );
    },
  );
}
