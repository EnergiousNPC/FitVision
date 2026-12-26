import 'dart:convert';

import 'package:fitvision/models/body_weight_entry.dart';
import 'package:fitvision/screens/progress/body_weight_screen.dart';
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
  testWidgets('BodyWeightScreen shows empty state, adds, edits, and deletes', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final records = <Map<String, dynamic>>[];

    Map<String, dynamic> buildSummary() {
      if (records.isEmpty) {
        return {
          'count': 0,
          'latest_weight_kg': null,
          'previous_weight_kg': null,
          'change_from_previous_kg': null,
          'total_change_kg': null,
        };
      }
      final latest = records.first['weight_kg'] as double;
      final first = records.last['weight_kg'] as double;
      final prev = records.length > 1
          ? records[1]['weight_kg'] as double
          : null;
      return {
        'count': records.length,
        'latest_weight_kg': latest,
        'previous_weight_kg': prev,
        'change_from_previous_kg': prev != null ? latest - prev : null,
        'total_change_kg': records.length > 1 ? latest - first : null,
      };
    }

    final api = ApiService(
      baseUrl: 'https://fitvision.example/api',
      client: MockClient((request) async {
        if (request.method == 'GET' && request.url.path == '/api/body-weight') {
          return _jsonResponse({
            'success': true,
            'data': {'records': records, 'summary': buildSummary()},
          });
        }
        if (request.method == 'POST' &&
            request.url.path == '/api/body-weight') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final entry = {
            'id': 1,
            'user_id': 1,
            'weight_kg': (body['weight_kg'] as num).toDouble(),
            'recorded_date': body['recorded_date'],
            'note': body['note'],
          };
          records.insert(0, entry);
          return _jsonResponse({
            'success': true,
            'data': entry,
          }, statusCode: 201);
        }
        if (request.method == 'PUT' &&
            request.url.path == '/api/body-weight/1') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          records[0]['weight_kg'] = (body['weight_kg'] as num).toDouble();
          records[0]['note'] = body['note'];
          return _jsonResponse({'success': true, 'data': records[0]});
        }
        if (request.method == 'DELETE' &&
            request.url.path == '/api/body-weight/1') {
          records.clear();
          return _jsonResponse({
            'success': true,
            'data': {'deleted': true, 'id': 1},
          });
        }
        return _jsonResponse({
          'success': false,
          'error': 'Not found',
        }, statusCode: 404);
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: BodyWeightScreen(api: api, token: 'test-token'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('No body weight measurements recorded yet'),
      findsOneWidget,
    );
    expect(find.text('—'), findsNWidgets(4));

    // Add measurement
    await tester.tap(find.text('Add weight'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '72.5');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('72.5 kg'), findsNWidgets(2)); // Summary + history item

    // Edit measurement
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '71.0');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('71 kg'), findsNWidgets(2));

    // Delete measurement
    await tester.ensureVisible(find.byIcon(Icons.delete_outline_rounded));
    await tester.tap(find.byIcon(Icons.delete_outline_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('No body weight measurements recorded yet'),
      findsOneWidget,
    );
  });

  testWidgets('BodyWeightScreen shows error state and retries', (
    WidgetTester tester,
  ) async {
    var fail = true;
    final api = ApiService(
      baseUrl: 'https://fitvision.example/api',
      client: MockClient((_) async {
        if (fail) {
          return _jsonResponse({
            'success': false,
            'error': 'Server unavailable',
          }, statusCode: 500);
        }
        return _jsonResponse({
          'success': true,
          'data': {
            'records': [
              {
                'id': 1,
                'weight_kg': 75.0,
                'recorded_date': '2026-12-20',
                'note': 'Morning',
              },
              {
                'id': 2,
                'weight_kg': 76.0,
                'recorded_date': '2026-12-10',
                'note': null,
              },
            ],
            'summary': {
              'count': 2,
              'latest_weight_kg': 75.0,
              'previous_weight_kg': 76.0,
              'change_from_previous_kg': -1.0,
              'total_change_kg': -1.0,
            },
          },
        });
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: BodyWeightScreen(api: api, token: 'test-token'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Server unavailable'), findsOneWidget);
    fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('75 kg'), findsNWidgets(2));
    expect(find.text('76 kg'), findsNWidgets(2));
    expect(find.text('-1 kg'), findsNWidgets(2));
  });

  test('ApiService.getBodyWeightHistory rejects malformed responses', () async {
    final api = ApiService(
      baseUrl: 'https://fitvision.example/api',
      client: MockClient(
        (_) async => _jsonResponse({
          'success': true,
          'data': {'records': 'bad', 'summary': {}},
        }),
      ),
    );
    await expectLater(
      api.getBodyWeightHistory('token'),
      throwsA(isA<ApiException>()),
    );
  });

  test(
    'body weight date picker policy prevents future dates and allows historical edits',
    () {
      final today = DateTime(2026, 12, 26, 15, 30);
      expect(bodyWeightMaxDate(today), DateTime(2026, 12, 26));
      expect(bodyWeightMinDate(), DateTime(2000));
      expect(bodyWeightMinDate(DateTime(1995, 5, 10)), DateTime(1995, 5, 10));
    },
  );
}
