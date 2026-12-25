import 'package:flutter/material.dart';

import '../../models/exercise.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/workout_eligibility.dart';
import '../exercises/exercise_detail_screen.dart';
import 'workout_session_screen.dart';

class DayWorkoutScreen extends StatefulWidget {
  const DayWorkoutScreen({
    super.key,
    required this.session,
    this.api,
    this.token,
    this.planName,
    this.scheduledDate,
    this.isCompleted = false,
  });

  final Map<String, dynamic> session;
  final ApiService? api;
  final String? token;
  final String? planName;
  final DateTime? scheduledDate;
  final bool isCompleted;

  @override
  State<DayWorkoutScreen> createState() => _DayWorkoutScreenState();
}

class _DayWorkoutScreenState extends State<DayWorkoutScreen> {
  late bool _isCompleted = widget.isCompleted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark
        ? AppColors.limeAccent
        : AppColors.limeAccentDark;

    final dayNumber = widget.session['day_number'] ?? '';
    final focus = widget.session['focus'] as String? ?? 'Workout';
    final rawExercises = widget.session['exercises'];
    final exercises = rawExercises is List
        ? rawExercises.whereType<Map<String, dynamic>>().toList()
        : <Map<String, dynamic>>[];

    final eligibility = widget.scheduledDate != null
        ? evaluateWorkoutStartEligibility(
            scheduledDate: widget.scheduledDate!,
            today: DateTime.now(),
            isCompleted: _isCompleted,
          )
        : _isCompleted
            ? const WorkoutStartEligibility(
                status: WorkoutStartStatus.completed,
                reason: 'This workout has already been completed.',
              )
            : const WorkoutStartEligibility(
                status: WorkoutStartStatus.eligible,
                reason: '',
              );

    return Scaffold(
      appBar: AppBar(title: Text('Day $dayNumber')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeaderCard(
                    context: context,
                    dayNumber: dayNumber,
                    focus: focus,
                    exerciseCount: exercises.length,
                    accentColor: accentColor,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Exercises',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (exercises.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'No matching exercises in the catalogue.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.7,
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    for (var i = 0; i < exercises.length; i++) ...[
                      _ExercisePlanCard(
                        order: i + 1,
                        item: exercises[i],
                        accentColor: accentColor,
                        isDark: isDark,
                        onTap: () => _openExerciseDetail(context, exercises[i]),
                      ),
                      if (i < exercises.length - 1) const SizedBox(height: 12),
                    ],
                  if (exercises.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: eligibility.canStart
                          ? () => _startWorkout(context)
                          : null,
                      icon: Icon(
                        eligibility.status == WorkoutStartStatus.completed
                            ? Icons.check_circle_outline_rounded
                            : eligibility.status == WorkoutStartStatus.future
                                ? Icons.lock_clock_outlined
                                : Icons.play_arrow_rounded,
                      ),
                      label: Text(
                        eligibility.status == WorkoutStartStatus.completed
                            ? 'Completed'
                            : eligibility.status == WorkoutStartStatus.future
                                ? 'Scheduled for later'
                                : 'Start Workout',
                      ),
                    ),
                    if (!eligibility.canStart) ...[
                      const SizedBox(height: 8),
                      Text(
                        eligibility.reason,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.7,
                          ),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _startWorkout(BuildContext context) async {
    final service = widget.api;
    final authToken = widget.token;
    if (service == null || authToken == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to record a workout.')),
      );
      return;
    }

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) => WorkoutSessionScreen(
          api: service,
          token: authToken,
          session: widget.session,
        ),
      ),
    );
    if (saved == true && mounted) {
      setState(() => _isCompleted = true);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Workout logged successfully.')),
        );
      }
    }
  }

  Widget _buildHeaderCard({
    required BuildContext context,
    required Object dayNumber,
    required String focus,
    required int exerciseCount,
    required Color accentColor,
    required bool isDark,
  }) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: isDark ? 0.16 : 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'DAY $dayNumber',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: accentColor,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              focus,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '$exerciseCount exercise${exerciseCount == 1 ? '' : 's'}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openExerciseDetail(BuildContext context, Map<String, dynamic> item) {
    final rawExercise = item['exercise'];
    if (rawExercise is! Map<String, dynamic>) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Exercise details are unavailable.')),
      );
      return;
    }

    try {
      final exercise = Exercise.fromJson(rawExercise);
      final exerciseId = exercise.id;
      if (exerciseId is! int) {
        throw const FormatException('Invalid exercise ID.');
      }

      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => ExerciseDetailScreen(
            exerciseId: exerciseId,
            api: widget.api,
            token: widget.token,
            initialExercise: exercise,
          ),
        ),
      );
    } on FormatException {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Exercise details are unavailable.')),
      );
    }
  }
}

class _ExercisePlanCard extends StatelessWidget {
  const _ExercisePlanCard({
    required this.order,
    required this.item,
    required this.accentColor,
    required this.isDark,
    required this.onTap,
  });

  final int order;
  final Map<String, dynamic> item;
  final Color accentColor;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rawExercise = item['exercise'];
    final exerciseMap = rawExercise is Map<String, dynamic>
        ? rawExercise
        : const <String, dynamic>{};

    final name = exerciseMap['name'] is String
        ? exerciseMap['name'] as String
        : 'Exercise';
    final muscleGroup = exerciseMap['muscle_group'] is String
        ? exerciseMap['muscle_group'] as String
        : null;
    final difficulty = exerciseMap['difficulty'] is String
        ? exerciseMap['difficulty'] as String
        : null;

    final volumeText = _formatVolume(item);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: isDark ? 0.16 : 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$order',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      volumeText,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.78,
                        ),
                      ),
                    ),
                    if (muscleGroup != null || difficulty != null) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (muscleGroup != null)
                            _MetaTag(label: muscleGroup, isDark: isDark),
                          if (difficulty != null)
                            _MetaTag(label: difficulty, isDark: isDark),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatVolume(Map<String, dynamic> item) {
    final sets = item['sets'];
    final reps = item['reps'];
    final durationSeconds = item['duration_seconds'] ?? item['duration'];

    final setsLabel = sets != null ? '$sets sets' : 'Sets';
    if (reps != null && reps.toString().isNotEmpty && reps != 0) {
      return '$setsLabel x $reps reps';
    }
    if (durationSeconds != null && durationSeconds.toString().isNotEmpty) {
      return '$setsLabel x ${durationSeconds}s';
    }
    return setsLabel;
  }
}

class _MetaTag extends StatelessWidget {
  const _MetaTag({required this.label, required this.isDark});

  final String label;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface.withValues(
          alpha: isDark ? 0.1 : 0.06,
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
