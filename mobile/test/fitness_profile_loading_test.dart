import 'dart:async';
import 'dart:convert';

import 'package:fitvision/screens/profile/fitness_profile_screen.dart';
import 'package:fitvision/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _response(Object? body, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: {'content-type': 'application/json'},
  );
}

Map<String, dynamic> _profile({
  String goal = 'build_muscle',
  String experience = 'intermediate',
  List<Map<String, dynamic>> equipment = const [
    {'id': 2, 'name': 'Dumbbell', 'description': 'Adjustable dumbbells.'},
    {'id': 3, 'name': 'Resistance Band', 'description': 'Resistance bands.'},
    {'id': 4, 'name': 'Barbell', 'description': 'Olympic barbell.'},
    {'id': 5, 'name': 'Pull-up Bar', 'description': 'Doorframe bar.'},
  ],
}) => {
  'id': 6,
  'user_id': 3,
  'height_cm': 181.0,
  'weight_kg': 83.0,
  'goal': goal,
  'experience_level': experience,
  'days_per_week': 5,
  'session_duration_minutes': 30,
  'updated_at': '2026-12-20T09:30:00+00:00',
  'equipment': equipment,
};

ApiService _apiWith(
  Future<http.Response> Function(http.Request request) handler,
) {
  return ApiService(
    client: MockClient(handler),
    baseUrl: 'http://localhost/api',
  );
}

void main() {
  testWidgets('profile editor loads and maps backend profile values', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'fitness_profile_goal': 'Fat Loss',
      'fitness_profile_experience': 'Beginner',
    });
    final api = _apiWith(
      (request) async => _response({'success': true, 'data': _profile()}),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: FitnessProfileScreen(api: api, token: 'jwt-token'),
      ),
    );
    await tester.pumpAndSettle();

    final fields = tester.widgetList<TextFormField>(find.byType(TextFormField));
    expect(fields.first.controller?.text, '181.0');
    expect(fields.elementAt(1).controller?.text, '83.0');
    expect(find.text('Muscle Gain'), findsOneWidget);
    expect(find.text('Intermediate'), findsOneWidget);
    expect(
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, 'Dumbbells'))
          .selected,
      isTrue,
    );
    expect(
      tester
          .widget<FilterChip>(
            find.widgetWithText(FilterChip, 'Resistance Bands'),
          )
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
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, 'Pull-up Bar'))
          .selected,
      isTrue,
    );
    expect(
      tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '5')).selected,
      isTrue,
    );
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '30 min'))
          .selected,
      isTrue,
    );
  });

  testWidgets('profile editor maps supported backend goals to UI labels', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    const goalLabels = {
      'build_muscle': 'Muscle Gain',
      'lose_weight': 'Fat Loss',
      'improve_endurance': 'Improve Endurance',
      'maintain': 'General Fitness',
    };

    for (final entry in goalLabels.entries) {
      final api = _apiWith(
        (request) async => _response({
          'success': true,
          'data': _profile(goal: entry.key, equipment: const []),
        }),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: FitnessProfileScreen(
            key: ValueKey(entry.key),
            api: api,
            token: 'jwt-token',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(entry.value), findsOneWidget);
    }
  });

  testWidgets('improve endurance goal survives profile edit and save', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    Map<String, dynamic>? savedProfile;
    final api = _apiWith((request) async {
      if (request.method == 'GET' && request.url.path == '/api/profile') {
        return _response({
          'success': true,
          'data': _profile(goal: 'improve_endurance', equipment: const []),
        });
      }
      if (request.method == 'GET' &&
          request.url.path == '/api/exercises/equipment') {
        return _response({'success': true, 'data': []});
      }
      if (request.method == 'PUT' &&
          request.url.path == '/api/profile/equipment') {
        return _response({'success': true, 'data': []});
      }
      if (request.method == 'PUT' && request.url.path == '/api/profile') {
        savedProfile = jsonDecode(request.body) as Map<String, dynamic>;
        return _response({'success': true, 'data': savedProfile});
      }
      return _response({
        'success': false,
        'error': 'Unexpected API request.',
      }, statusCode: 404);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: FitnessProfileScreen(api: api, token: 'jwt-token'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Improve Endurance'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Improve Endurance').last);
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, '182');
    await tester.enterText(fields.at(1), '83');
    await tester.ensureVisible(find.text('Save profile'));
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();

    expect(savedProfile, isNotNull);
    expect(savedProfile?['height_cm'], 182.0);
    expect(savedProfile?['goal'], 'improve_endurance');
    expect(
      find.text('Fitness profile saved and synced to your account.'),
      findsOneWidget,
    );
    expect(
      (await SharedPreferences.getInstance()).getString('fitness_profile_goal'),
      'Improve Endurance',
    );
  });

  testWidgets('profile editor keeps local values when server loading fails', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'fitness_profile_height': '170',
      'fitness_profile_weight': '68',
      'fitness_profile_goal': 'General Fitness',
      'fitness_profile_experience': 'Beginner',
      'fitness_profile_equipment': ['Barbell'],
      'fitness_profile_workout_days': 2,
      'fitness_profile_session_duration': 45,
    });
    final api = _apiWith(
      (request) async => _response({
        'success': false,
        'error': 'Account profile unavailable.',
      }, statusCode: 503),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: FitnessProfileScreen(api: api, token: 'jwt-token'),
      ),
    );
    await tester.pumpAndSettle();

    final fields = tester.widgetList<TextFormField>(find.byType(TextFormField));
    expect(fields.first.controller?.text, '170');
    expect(fields.elementAt(1).controller?.text, '68');
    expect(find.text('General Fitness'), findsOneWidget);
    expect(find.text('Beginner'), findsOneWidget);
    expect(
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, 'Barbell'))
          .selected,
      isTrue,
    );
    expect(
      tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '2')).selected,
      isTrue,
    );
    expect(
      find.textContaining(
        'Showing saved preferences on this device. Account profile unavailable.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('profile loading does not update the screen after disposal', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final requestStarted = Completer<void>();
    final response = Completer<http.Response>();
    final api = _apiWith((request) {
      requestStarted.complete();
      return response.future;
    });

    await tester.pumpWidget(
      MaterialApp(
        home: FitnessProfileScreen(api: api, token: 'jwt-token'),
      ),
    );
    await requestStarted.future;
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    response.complete(_response({'success': true, 'data': _profile()}));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(tester.takeException(), isNull);
  });

  testWidgets('profile editor maps and saves all 8 catalogue equipment types', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    const allCatalogueEquipment = [
      {'id': 1, 'name': 'Barbell', 'description': 'Olympic barbell.'},
      {'id': 2, 'name': 'Dumbbell', 'description': 'Adjustable dumbbells.'},
      {'id': 3, 'name': 'Resistance Band', 'description': 'Resistance band.'},
      {'id': 4, 'name': 'Pull-up Bar', 'description': 'Doorframe bar.'},
      {'id': 5, 'name': 'Bench', 'description': 'Adjustable bench.'},
      {'id': 6, 'name': 'Kettlebell', 'description': 'Cast-iron kettlebell.'},
      {'id': 7, 'name': 'Cable Machine', 'description': 'Cable pulley machine.'},
      {'id': 8, 'name': 'Treadmill', 'description': 'Motorised treadmill.'},
    ];
    List<int>? savedEquipmentIds;
    final api = _apiWith((request) async {
      if (request.method == 'GET' && request.url.path == '/api/profile') {
        return _response({
          'success': true,
          'data': _profile(equipment: allCatalogueEquipment),
        });
      }
      if (request.method == 'GET' &&
          request.url.path == '/api/exercises/equipment') {
        return _response({'success': true, 'data': allCatalogueEquipment});
      }
      if (request.method == 'PUT' &&
          request.url.path == '/api/profile/equipment') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        savedEquipmentIds = List<int>.from(body['equipment_ids'] as List);
        return _response({'success': true, 'data': allCatalogueEquipment});
      }
      if (request.method == 'PUT' && request.url.path == '/api/profile') {
        return _response({'success': true, 'data': jsonDecode(request.body)});
      }
      return _response({'success': false, 'error': 'Unexpected'}, statusCode: 404);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: FitnessProfileScreen(api: api, token: 'jwt-token'),
      ),
    );
    await tester.pumpAndSettle();

    for (final label in const [
      'Dumbbells',
      'Barbell',
      'Resistance Bands',
      'Pull-up Bar',
      'Bench',
      'Kettlebell',
      'Cable Machine',
      'Treadmill',
    ]) {
      expect(
        tester.widget<FilterChip>(find.widgetWithText(FilterChip, label)).selected,
        isTrue,
        reason: '$label should be selected after loading all 8 equipment types',
      );
    }

    await tester.ensureVisible(find.text('Save profile'));
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();

    expect(savedEquipmentIds, unorderedEquals([1, 2, 3, 4, 5, 6, 7, 8]));
  });

  testWidgets('profile editor preserves unmapped server equipment labels', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final api = _apiWith((request) async {
      if (request.method == 'GET' && request.url.path == '/api/profile') {
        return _response({
          'success': true,
          'data': _profile(
            equipment: const [
              {'id': 2, 'name': 'Dumbbell', 'description': 'Dumbbells.'},
              {'id': 99, 'name': 'Rowing Machine', 'description': 'Rower.'},
            ],
          ),
        });
      }
      return _response({'success': false, 'error': 'Unexpected'}, statusCode: 404);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: FitnessProfileScreen(api: api, token: 'jwt-token'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, 'Dumbbells'))
          .selected,
      isTrue,
    );
    expect(
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, 'Rowing Machine'))
          .selected,
      isTrue,
    );
  });

  testWidgets(
    'profile editor preserves local equipment when server equipment is malformed',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({
        'fitness_profile_height': '175',
        'fitness_profile_weight': '72',
        'fitness_profile_equipment': ['Kettlebell', 'Bench'],
      });
      final api = _apiWith(
        (request) async => _response({
          'success': true,
          'data': {
            'id': 6,
            'user_id': 3,
            'height_cm': 175.0,
            'weight_kg': 72.0,
            'goal': 'maintain',
            'experience_level': 'beginner',
            'days_per_week': 3,
            'session_duration_minutes': 45,
            'updated_at': '2026-12-20T09:30:00+00:00',
            'equipment': null,
          },
        }),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: FitnessProfileScreen(api: api, token: 'jwt-token'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<FilterChip>(find.widgetWithText(FilterChip, 'Kettlebell'))
            .selected,
        isTrue,
      );
      expect(
        tester
            .widget<FilterChip>(find.widgetWithText(FilterChip, 'Bench'))
            .selected,
        isTrue,
      );
    },
  );
}
