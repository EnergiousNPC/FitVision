import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fitvision/models/exercise.dart';
import 'package:fitvision/screens/exercises/exercise_detail_screen.dart';

void main() {
  group('extractYouTubeVideoId', () {
    test('extracts ID from supported YouTube URL formats', () {
      expect(
        extractYouTubeVideoId('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
        'dQw4w9WgXcQ',
      );
      expect(
        extractYouTubeVideoId('https://youtu.be/dQw4w9WgXcQ'),
        'dQw4w9WgXcQ',
      );
      expect(
        extractYouTubeVideoId('https://youtube.com/shorts/dQw4w9WgXcQ'),
        'dQw4w9WgXcQ',
      );
      expect(
        extractYouTubeVideoId('https://www.youtube.com/embed/dQw4w9WgXcQ'),
        'dQw4w9WgXcQ',
      );
      expect(extractYouTubeVideoId('not-a-url'), isNull);
      expect(
        extractYouTubeVideoId('https://youtube.com.evil.example/watch?v=abc'),
        isNull,
      );
      expect(extractYouTubeVideoId(null), isNull);
    });
  });

  group('ExerciseDetailScreen video preview', () {
    testWidgets('hides video preview when videoUrl is null', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ExerciseDetailScreen(
            exerciseId: 1,
            initialExercise: Exercise(
              id: 1,
              name: 'Push-Up',
              difficulty: 'beginner',
              videoUrl: null,
            ),
          ),
        ),
      );

      expect(find.text('Watch demonstration'), findsNothing);
    });

    testWidgets('hides video preview when videoUrl is empty', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ExerciseDetailScreen(
            exerciseId: 1,
            initialExercise: Exercise(
              id: 1,
              name: 'Push-Up',
              difficulty: 'beginner',
              videoUrl: '  ',
            ),
          ),
        ),
      );

      expect(find.text('Watch demonstration'), findsNothing);
    });

    testWidgets('hides video preview when videoUrl is not a supported URL', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ExerciseDetailScreen(
            exerciseId: 1,
            initialExercise: Exercise(
              id: 1,
              name: 'Push-Up',
              difficulty: 'beginner',
              videoUrl: 'https://example.com/demo',
            ),
          ),
        ),
      );

      expect(find.text('Push-Up'), findsOneWidget);
      expect(find.text('Watch demonstration'), findsNothing);
    });

    testWidgets('shows video preview and launches URL when tapped', (
      WidgetTester tester,
    ) async {
      Uri? launchedUri;
      const url = 'https://www.youtube.com/watch?v=dQw4w9WgXcQ';

      await tester.pumpWidget(
        MaterialApp(
          home: ExerciseDetailScreen(
            exerciseId: 1,
            initialExercise: const Exercise(
              id: 1,
              name: 'Push-Up',
              difficulty: 'beginner',
              videoUrl: url,
            ),
            onLaunchVideo: (uri) async {
              launchedUri = uri;
              return true;
            },
          ),
        ),
      );

      expect(find.text('Watch demonstration'), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
      await tester.tap(find.text('Watch demonstration'));
      await tester.pump();

      expect(launchedUri, Uri.parse(url));
    });
  });
}
