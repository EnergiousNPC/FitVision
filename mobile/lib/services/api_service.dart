import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/custom_exercise.dart';
import '../models/custom_workout_plan.dart';
import '../models/body_weight_entry.dart';
import '../models/exercise.dart';

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthSession {
  const AuthSession({required this.token, required this.username});

  final String token;
  final String username;
}

class ApiService {
  ApiService({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl =
          baseUrl ??
          const String.fromEnvironment(
            'FITVISION_API_URL',
            defaultValue: 'http://10.0.2.2:5000/api',
          );

  final http.Client _client;
  final String _baseUrl;

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final data = await _request(
      'POST',
      '/auth/login',
      body: {'email': email, 'password': password},
    );
    return _authSession(data);
  }

  Future<AuthSession> register({
    required String username,
    required String email,
    required String password,
  }) async {
    final data = await _request(
      'POST',
      '/auth/register',
      body: {'username': username, 'email': email, 'password': password},
    );
    return _authSession(data);
  }

  Future<AuthSession> loginWithGoogle({required String idToken}) async {
    final data = await _request(
      'POST',
      '/auth/google',
      body: {'id_token': idToken},
    );
    return _authSession(data);
  }

  Future<Map<String, dynamic>> getFitnessProfile(String token) async {
    final data = await _request('GET', '/profile', token: token);
    if (data is! Map<String, dynamic> || !_isFitnessProfile(data)) {
      throw const ApiException('The fitness profile response was invalid.');
    }
    return data;
  }

  Future<void> saveFitnessProfile({
    required String token,
    required Map<String, Object?> profile,
    required List<String> equipmentLabels,
  }) async {
    final equipment = await _request(
      'GET',
      '/exercises/equipment',
      token: token,
    );
    if (equipment is! List) {
      throw const ApiException('The equipment catalogue response was invalid.');
    }

    final idsByName = <String, int>{};
    for (final item in equipment) {
      if (item is! Map<String, dynamic> ||
          item['name'] is! String ||
          item['id'] is! int) {
        throw const ApiException(
          'The equipment catalogue response was invalid.',
        );
      }
      idsByName[item['name'] as String] = item['id'] as int;
    }

    const equipmentNames = {
      'Dumbbells': 'Dumbbell',
      'Barbell': 'Barbell',
      'Resistance Bands': 'Resistance Band',
      'Pull-up Bar': 'Pull-up Bar',
      'Bench': 'Bench',
      'Kettlebell': 'Kettlebell',
      'Cable Machine': 'Cable Machine',
      'Treadmill': 'Treadmill',
    };
    final equipmentIds = <int>[];
    for (final label in equipmentLabels) {
      if (label == 'No Equipment') {
        continue;
      }

      final catalogueName = equipmentNames[label] ?? label;
      final equipmentId = idsByName[catalogueName];
      if (equipmentId == null) {
        throw ApiException(
          '"$label" is not currently supported by the backend equipment '
          'catalogue. Choose a listed equipment type to sync this profile.',
        );
      }
      if (!equipmentIds.contains(equipmentId)) {
        equipmentIds.add(equipmentId);
      }
    }

    await _request(
      'PUT',
      '/profile/equipment',
      token: token,
      body: {'equipment_ids': equipmentIds},
    );
    try {
      await _request('PUT', '/profile', token: token, body: profile);
    } on ApiException catch (error) {
      throw ApiException(
        'Equipment was saved to your account, but profile details could not '
        'be confirmed. Your profile may be partially synchronized. '
        '${error.message}',
      );
    }
  }

  Future<List<Map<String, dynamic>>> getPlans(String token) async {
    final data = await _request('GET', '/plans', token: token);
    if (data is! List) {
      throw const ApiException('The workout plan list response was invalid.');
    }
    final plans = <Map<String, dynamic>>[];
    for (final item in data) {
      if (item is! Map<String, dynamic>) {
        throw const ApiException('The workout plan list response was invalid.');
      }
      plans.add(item);
    }
    return plans;
  }

  Future<Map<String, dynamic>> getPlan(String token, int planId) async {
    final data = await _request('GET', '/plans/$planId', token: token);
    if (data is! Map<String, dynamic>) {
      throw const ApiException('The workout plan response was invalid.');
    }
    return data;
  }

  Future<Map<String, dynamic>> generatePlan(String token) async {
    final data = await _request(
      'POST',
      '/plans/generate',
      token: token,
      body: const {},
    );
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        'The generated workout plan response was invalid.',
      );
    }
    return data;
  }

  Future<Map<String, dynamic>> logWorkout({
    required String token,
    required Map<String, Object?> workout,
  }) async {
    final data = await _request('POST', '/logs', token: token, body: workout);
    if (data is! Map<String, dynamic>) {
      throw const ApiException('The workout log response was invalid.');
    }
    return data;
  }

  Future<List<Map<String, dynamic>>> getWorkoutLogs(String token) async {
    final data = await _request('GET', '/logs', token: token);
    if (data is! List) {
      throw const ApiException('The workout log list response was invalid.');
    }
    final logs = <Map<String, dynamic>>[];
    for (final item in data) {
      if (item is! Map<String, dynamic> || !_isWorkoutLogSummary(item)) {
        throw const ApiException('The workout log list response was invalid.');
      }
      logs.add(item);
    }
    return logs;
  }

  Future<Map<String, dynamic>> getWorkoutLog(String token, int logId) async {
    final data = await _request('GET', '/logs/$logId', token: token);
    if (data is! Map<String, dynamic> || !_isDetailedWorkoutLog(data)) {
      throw const ApiException('The workout log response was invalid.');
    }
    return data;
  }

  Future<BodyWeightHistoryData> getBodyWeightHistory(String token) async {
    final data = await _request('GET', '/body-weight', token: token);
    if (data is! Map<String, dynamic>) {
      throw const ApiException('The body weight response was invalid.');
    }
    final rawRecords = data['records'];
    final rawSummary = data['summary'];
    if (rawRecords is! List || rawSummary is! Map<String, dynamic>) {
      throw const ApiException('The body weight response was invalid.');
    }
    try {
      final records = <BodyWeightEntry>[];
      for (final item in rawRecords) {
        if (item is! Map<String, dynamic>) {
          throw const ApiException('The body weight response was invalid.');
        }
        records.add(BodyWeightEntry.fromJson(item));
      }
      return BodyWeightHistoryData(
        records: records,
        summary: BodyWeightSummary.fromJson(rawSummary),
      );
    } on FormatException {
      throw const ApiException('The body weight response was invalid.');
    }
  }

  Future<BodyWeightEntry> saveBodyWeight(
    String token, {
    required double weightKg,
    required DateTime recordedDate,
    String? note,
  }) async {
    final data = await _request(
      'POST',
      '/body-weight',
      token: token,
      body: {
        'weight_kg': weightKg,
        'recorded_date': _formatIsoDate(recordedDate),
        'note': note?.trim().isEmpty ?? true ? null : note!.trim(),
      },
    );
    if (data is! Map<String, dynamic>) {
      throw const ApiException('The body weight response was invalid.');
    }
    try {
      return BodyWeightEntry.fromJson(data);
    } on FormatException {
      throw const ApiException('The body weight response was invalid.');
    }
  }

  Future<BodyWeightEntry> updateBodyWeight(
    String token,
    int recordId, {
    required double weightKg,
    required DateTime recordedDate,
    String? note,
  }) async {
    final data = await _request(
      'PUT',
      '/body-weight/$recordId',
      token: token,
      body: {
        'weight_kg': weightKg,
        'recorded_date': _formatIsoDate(recordedDate),
        'note': note?.trim().isEmpty ?? true ? null : note!.trim(),
      },
    );
    if (data is! Map<String, dynamic>) {
      throw const ApiException('The body weight response was invalid.');
    }
    try {
      return BodyWeightEntry.fromJson(data);
    } on FormatException {
      throw const ApiException('The body weight response was invalid.');
    }
  }

  Future<void> deleteBodyWeight(String token, int recordId) async {
    await _request('DELETE', '/body-weight/$recordId', token: token);
  }

  String _formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<List<Exercise>> getExercises(
    String token, {
    String? muscle,
    String? difficulty,
    int? equipmentId,
  }) async {
    final query = <String, String>{};
    if (muscle != null && muscle.isNotEmpty) {
      query['muscle'] = muscle;
    }
    if (difficulty != null && difficulty.isNotEmpty) {
      query['difficulty'] = difficulty;
    }
    if (equipmentId != null) {
      query['equipment_id'] = '$equipmentId';
    }

    final data = await _request(
      'GET',
      '/exercises',
      token: token,
      query: query,
    );
    if (data is! List) {
      throw const ApiException('The exercise list response was invalid.');
    }
    final exercises = <Exercise>[];
    for (final item in data) {
      if (item is! Map<String, dynamic>) {
        throw const ApiException('The exercise list response was invalid.');
      }
      try {
        exercises.add(Exercise.fromJson(item));
      } on FormatException catch (error) {
        throw ApiException(error.message);
      }
    }
    return exercises;
  }

  Future<Exercise> getExercise(String token, int exerciseId) async {
    final data = await _request('GET', '/exercises/$exerciseId', token: token);
    if (data is! Map<String, dynamic>) {
      throw const ApiException('The exercise response was invalid.');
    }
    try {
      return Exercise.fromJson(data);
    } on FormatException catch (error) {
      throw ApiException(error.message);
    }
  }

  Future<List<Map<String, dynamic>>> getEquipment(String token) async {
    final data = await _request('GET', '/exercises/equipment', token: token);
    if (data is! List) {
      throw const ApiException('The equipment catalogue response was invalid.');
    }
    final equipment = <Map<String, dynamic>>[];
    for (final item in data) {
      if (item is! Map<String, dynamic>) {
        throw const ApiException(
          'The equipment catalogue response was invalid.',
        );
      }
      equipment.add(item);
    }
    return equipment;
  }

  Future<List<CustomExercise>> getMyExercises(String token) async {
    final data = await _request('GET', '/my-exercises', token: token);
    if (data is! List) {
      throw const ApiException('The custom exercises response was invalid.');
    }
    try {
      return data
          .map((item) => CustomExercise.fromJson(item as Map<String, dynamic>))
          .toList();
    } on TypeError {
      throw const ApiException('The custom exercises response was invalid.');
    } on FormatException catch (error) {
      throw ApiException(error.message);
    }
  }

  Future<CustomExercise> createMyExercise(
    String token,
    Map<String, Object?> payload,
  ) async {
    final data = await _request(
      'POST',
      '/my-exercises',
      token: token,
      body: payload,
    );
    if (data is! Map<String, dynamic>) {
      throw const ApiException('The custom exercise response was invalid.');
    }
    try {
      return CustomExercise.fromJson(data);
    } on FormatException catch (error) {
      throw ApiException(error.message);
    }
  }

  Future<CustomExercise> updateMyExercise(
    String token,
    int exerciseId,
    Map<String, Object?> payload,
  ) async {
    final data = await _request(
      'PUT',
      '/my-exercises/$exerciseId',
      token: token,
      body: payload,
    );
    if (data is! Map<String, dynamic>) {
      throw const ApiException('The custom exercise response was invalid.');
    }
    try {
      return CustomExercise.fromJson(data);
    } on FormatException catch (error) {
      throw ApiException(error.message);
    }
  }

  Future<void> deleteMyExercise(String token, int exerciseId) async {
    await _request('DELETE', '/my-exercises/$exerciseId', token: token);
  }

  Future<CustomPlanConfig> getCustomPlanConfig(String token) async {
    final data = await _request('GET', '/custom-plans/config', token: token);
    if (data is! Map<String, dynamic>) {
      throw const ApiException('The custom plan config response was invalid.');
    }
    try {
      return CustomPlanConfig.fromJson(data);
    } on FormatException catch (error) {
      throw ApiException(error.message);
    }
  }

  Future<List<CustomWorkoutPlanSummary>> getCustomPlans(String token) async {
    final data = await _request('GET', '/custom-plans', token: token);
    if (data is! List) {
      throw const ApiException('The custom plans response was invalid.');
    }
    try {
      return data
          .map(
            (item) =>
                CustomWorkoutPlanSummary.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    } on TypeError {
      throw const ApiException('The custom plans response was invalid.');
    } on FormatException catch (error) {
      throw ApiException(error.message);
    }
  }

  Future<CustomWorkoutPlan> getCustomPlan(String token, int planId) async {
    final data = await _request('GET', '/custom-plans/$planId', token: token);
    if (data is! Map<String, dynamic>) {
      throw const ApiException('The custom plan response was invalid.');
    }
    try {
      return CustomWorkoutPlan.fromJson(data);
    } on FormatException catch (error) {
      throw ApiException(error.message);
    }
  }

  Future<CustomWorkoutPlan> createCustomPlan(
    String token,
    Map<String, Object?> payload,
  ) async {
    final data = await _request(
      'POST',
      '/custom-plans',
      token: token,
      body: payload,
    );
    if (data is! Map<String, dynamic>) {
      throw const ApiException('The custom plan response was invalid.');
    }
    try {
      return CustomWorkoutPlan.fromJson(data);
    } on FormatException catch (error) {
      throw ApiException(error.message);
    }
  }

  Future<CustomWorkoutPlan> updateCustomPlan(
    String token,
    int planId,
    Map<String, Object?> payload,
  ) async {
    final data = await _request(
      'PUT',
      '/custom-plans/$planId',
      token: token,
      body: payload,
    );
    if (data is! Map<String, dynamic>) {
      throw const ApiException('The custom plan response was invalid.');
    }
    try {
      return CustomWorkoutPlan.fromJson(data);
    } on FormatException catch (error) {
      throw ApiException(error.message);
    }
  }

  Future<void> deleteCustomPlan(String token, int planId) async {
    await _request('DELETE', '/custom-plans/$planId', token: token);
  }

  AuthSession _authSession(Object? data) {
    if (data is! Map<String, dynamic> ||
        data['access_token'] is! String ||
        data['user'] is! Map<String, dynamic>) {
      throw const ApiException('The authentication response was invalid.');
    }
    final user = data['user'] as Map<String, dynamic>;
    final username = user['username'];
    return AuthSession(
      token: data['access_token'] as String,
      username: username is String && username.isNotEmpty ? username : 'there',
    );
  }

  bool _isWorkoutLogSummary(Map<String, dynamic> value) {
    return value['id'] is int &&
        value['user_id'] is int &&
        (value['plan_session_id'] == null || value['plan_session_id'] is int) &&
        (value['logged_at'] == null || value['logged_at'] is String) &&
        (value['duration_minutes'] == null ||
            value['duration_minutes'] is int) &&
        (value['notes'] == null || value['notes'] is String);
  }

  bool _isDetailedWorkoutLog(Map<String, dynamic> value) {
    if (!_isWorkoutLogSummary(value)) return false;
    final sets = value['sets'];
    if (sets is! List) return false;
    return sets.every(_isWorkoutLogSet);
  }

  bool _isFitnessProfile(Map<String, dynamic> value) {
    final equipment = value['equipment'];
    return value['id'] is int &&
        value['user_id'] is int &&
        value.containsKey('height_cm') &&
        (value['height_cm'] == null || value['height_cm'] is num) &&
        value.containsKey('weight_kg') &&
        (value['weight_kg'] == null || value['weight_kg'] is num) &&
        value.containsKey('goal') &&
        (value['goal'] == null || value['goal'] is String) &&
        value.containsKey('experience_level') &&
        (value['experience_level'] == null ||
            value['experience_level'] is String) &&
        value.containsKey('days_per_week') &&
        (value['days_per_week'] == null || value['days_per_week'] is int) &&
        value.containsKey('session_duration_minutes') &&
        (value['session_duration_minutes'] == null ||
            value['session_duration_minutes'] is int) &&
        value.containsKey('updated_at') &&
        (value['updated_at'] == null || value['updated_at'] is String) &&
        equipment is List &&
        equipment.every(
          (item) =>
              item is Map<String, dynamic> &&
              item['id'] is int &&
              item['name'] is String &&
              (item['description'] == null || item['description'] is String),
        );
  }

  bool _isWorkoutLogSet(Object? value) {
    if (value is! Map<String, dynamic>) return false;
    final exerciseId = value['exercise_id'];
    final customExerciseId = value['custom_exercise_id'];
    final hasSource = value.containsKey('source');
    final source = value['source'];

    final bool validReference;
    if (hasSource) {
      if (source == 'public') {
        validReference = exerciseId is int && customExerciseId == null;
      } else if (source == 'custom') {
        validReference = exerciseId == null && customExerciseId is int;
      } else {
        validReference = false;
      }
    } else {
      validReference = exerciseId is int && customExerciseId == null;
    }

    return value['id'] is int &&
        validReference &&
        value.containsKey('exercise_name') &&
        (value['exercise_name'] == null || value['exercise_name'] is String) &&
        value['set_number'] is int &&
        value.containsKey('reps_completed') &&
        (value['reps_completed'] == null || value['reps_completed'] is int) &&
        value.containsKey('weight_kg') &&
        (value['weight_kg'] == null || value['weight_kg'] is num) &&
        value.containsKey('duration_seconds') &&
        (value['duration_seconds'] == null ||
            value['duration_seconds'] is int) &&
        value.containsKey('rpe') &&
        (value['rpe'] == null || value['rpe'] is int);
  }

  Future<Object?> _request(
    String method,
    String path, {
    String? token,
    Map<String, Object?>? body,
    Map<String, String>? query,
  }) async {
    late final Uri uri;
    try {
      var url = '${_baseUrl.replaceFirst(RegExp(r'/$'), '')}$path';
      if (query != null && query.isNotEmpty) {
        url += '?${Uri(queryParameters: query).query}';
      }
      uri = Uri.parse(url);
    } on FormatException {
      throw const ApiException(
        'The FitVision API address is invalid. Check FITVISION_API_URL.',
      );
    }
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }

    late final http.Response response;
    try {
      switch (method) {
        case 'GET':
          response = await _client.get(uri, headers: headers);
          break;
        case 'POST':
          response = await _client.post(
            uri,
            headers: headers,
            body: jsonEncode(body ?? const {}),
          );
          break;
        case 'PUT':
          response = await _client.put(
            uri,
            headers: headers,
            body: jsonEncode(body ?? const {}),
          );
          break;
        case 'DELETE':
          response = await _client.delete(uri, headers: headers);
          break;
        default:
          throw ApiException('Unsupported API request method: $method.');
      }
    } on http.ClientException {
      throw const ApiException(
        'Could not connect to FitVision. Check the API address and that the '
        'Flask server is running.',
      );
    }

    late final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const ApiException('The server returned invalid JSON.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('The server returned an invalid response.');
    }
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        decoded['success'] != true) {
      final message = decoded['error'];
      throw ApiException(
        message is String ? message : 'The server request failed.',
      );
    }
    return decoded['data'];
  }
}
