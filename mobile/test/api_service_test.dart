import 'dart:convert';

import 'package:fitvision/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _response(Object? body, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(body),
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

Map<String, dynamic> _summary() => {
  'id': 8,
  'user_id': 3,
  'plan_session_id': null,
  'logged_at': '2026-12-20T09:30:00+00:00',
  'duration_minutes': 45,
  'notes': 'Felt strong',
};

Map<String, dynamic> _set() => {
  'id': 16,
  'exercise_id': 5,
  'exercise_name': 'Bench Press',
  'set_number': 2,
  'reps_completed': 10,
  'weight_kg': 52.5,
  'duration_seconds': null,
  'rpe': 8,
};

void main() {
  test(
    'GET /logs returns typed summaries and sends JWT authorization',
    () async {
      final api = _apiWith((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/logs');
        expect(request.headers['Authorization'], 'Bearer jwt-token');
        return _response({
          'success': true,
          'data': [_summary()],
        });
      });

      final logs = await api.getWorkoutLogs('jwt-token');

      expect(logs, [_summary()]);
      expect(logs.single['id'], 8);
    },
  );

  test(
    'GET /logs/<id> returns detailed log sets and sends JWT authorization',
    () async {
      final detailedLog = {
        ..._summary(),
        'sets': [_set()],
      };
      final api = _apiWith((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/logs/8');
        expect(request.headers['Authorization'], 'Bearer jwt-token');
        return _response({'success': true, 'data': detailedLog});
      });

      final log = await api.getWorkoutLog('jwt-token', 8);

      expect(log, detailedLog);
      expect(log['sets'], [_set()]);
    },
  );

  test('workout log methods reject malformed response structures', () async {
    final api = _apiWith((request) async {
      if (request.url.path == '/api/logs') {
        final malformedSummary = _summary()..remove('id');
        return _response({
          'success': true,
          'data': [malformedSummary],
        });
      }
      final malformedSet = _set()..remove('set_number');
      return _response({
        'success': true,
        'data': {
          ..._summary(),
          'sets': [malformedSet],
        },
      });
    });

    await expectLater(
      api.getWorkoutLogs('jwt-token'),
      throwsA(isA<ApiException>()),
    );
    await expectLater(
      api.getWorkoutLog('jwt-token', 8),
      throwsA(isA<ApiException>()),
    );
  });

  test('workout log methods surface API errors and invalid JSON', () async {
    final apiError = _apiWith(
      (request) async => _response({
        'success': false,
        'error': 'Authentication required.',
      }, statusCode: 401),
    );
    await expectLater(
      apiError.getWorkoutLogs('expired-token'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          'Authentication required.',
        ),
      ),
    );

    final malformedJson = _apiWith(
      (request) async => http.Response('not json', 200),
    );
    await expectLater(
      malformedJson.getWorkoutLog('jwt-token', 8),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          'The server returned invalid JSON.',
        ),
      ),
    );
  });
}
