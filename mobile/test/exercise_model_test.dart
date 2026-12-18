import 'package:flutter_test/flutter_test.dart';

import 'package:fitvision/models/exercise.dart';

void main() {
  group('Exercise.fromJson video_url', () {
    test('parses a valid video_url', () {
      const url = 'https://www.youtube.com/watch?v=dQw4w9WgXcQ';
      final exercise = Exercise.fromJson({
        'id': 1,
        'name': 'Push-Up',
        'muscle_group': 'chest',
        'difficulty': 'beginner',
        'video_url': url,
      });

      expect(exercise.videoUrl, url);
    });

    test('parses a null video_url as null', () {
      final exercise = Exercise.fromJson({
        'id': 2,
        'name': 'Squat',
        'muscle_group': 'legs',
        'difficulty': 'beginner',
        'video_url': null,
      });

      expect(exercise.videoUrl, isNull);
    });

    test('parses missing video_url field as null', () {
      final exercise = Exercise.fromJson({
        'id': 3,
        'name': 'Plank',
        'muscle_group': 'core',
        'difficulty': 'beginner',
      });

      expect(exercise.videoUrl, isNull);
    });
  });
}
