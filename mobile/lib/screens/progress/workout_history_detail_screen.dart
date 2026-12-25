import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../utils/app_colors.dart';

class WorkoutHistoryDetailScreen extends StatefulWidget {
  const WorkoutHistoryDetailScreen({
    super.key,
    required this.logId,
    this.api,
    this.token,
    this.initialSummary,
  });

  final int logId;
  final ApiService? api;
  final String? token;
  final Map<String, dynamic>? initialSummary;

  @override
  State<WorkoutHistoryDetailScreen> createState() =>
      _WorkoutHistoryDetailScreenState();
}

class _WorkoutHistoryDetailScreenState
    extends State<WorkoutHistoryDetailScreen> {
  Map<String, dynamic>? _detail;
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _detail = widget.initialSummary;
    if (widget.api != null && widget.token != null) {
      unawaited(_loadDetail());
    }
  }

  Future<void> _loadDetail() async {
    final api = widget.api;
    final token = widget.token;
    if (api == null || token == null) {
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final detail = await api.getWorkoutLog(token, widget.logId);
      if (mounted) {
        setState(() => _detail = detail);
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Failed to load workout details.');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark
        ? AppColors.limeAccent
        : AppColors.limeAccentDark;
    final authenticated = widget.api != null && widget.token != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Workout details'),
        actions: [
          if (authenticated)
            IconButton(
              tooltip: 'Refresh',
              onPressed: _isLoading ? null : _loadDetail,
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: _buildBody(
          context: context,
          authenticated: authenticated,
          accentColor: accentColor,
          isDark: isDark,
        ),
      ),
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required bool authenticated,
    required Color accentColor,
    required bool isDark,
  }) {
    final theme = Theme.of(context);

    if (!authenticated && _detail == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Sign in to view workout details.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
        ),
      );
    }

    if (_isLoading && (_detail == null || _detail!['sets'] is! List)) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && (_detail == null || _detail!['sets'] is! List)) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 44,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: 12),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _loadDetail,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final detail = _detail ?? const <String, dynamic>{};
    final rawSets = detail['sets'];
    final sets = rawSets is List
        ? rawSets.whereType<Map<String, dynamic>>().toList()
        : const <Map<String, dynamic>>[];
    final groups = _groupSetsByExercise(sets);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildOverviewCard(context, detail, accentColor, isDark),
                const SizedBox(height: 20),
                Text(
                  'Exercises performed',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                if (groups.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline_rounded, color: accentColor),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'No recorded sets for this workout.',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  for (final group in groups) ...[
                    _buildExerciseCard(context, group, accentColor, isDark),
                    const SizedBox(height: 12),
                  ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOverviewCard(
    BuildContext context,
    Map<String, dynamic> detail,
    Color accentColor,
    bool isDark,
  ) {
    final theme = Theme.of(context);
    final title = _resolveWorkoutTitle(detail);
    final dateText = _formatDateTime(detail['logged_at']);
    final duration = detail['duration_minutes'];
    final notes = detail['notes'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: isDark ? 0.16 : 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.fitness_center_rounded,
                    color: accentColor,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (dateText != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          dateText,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.72,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (duration is num && duration.isFinite) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Duration: ${duration.round()} min',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ],
            if (notes is String && notes.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                notes.trim(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildExerciseCard(
    BuildContext context,
    _ExerciseSetGroup group,
    Color accentColor,
    bool isDark,
  ) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    group.exerciseName,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (group.sourceLabel != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(
                        alpha: isDark ? 0.16 : 0.14,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      group.sourceLabel!,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: accentColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            for (final set in group.sets)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: _buildSetRow(context, set),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSetRow(BuildContext context, Map<String, dynamic> set) {
    final theme = Theme.of(context);
    final setNumber = set['set_number'];
    final reps = set['reps_completed'];
    final weight = set['weight_kg'];
    final duration = set['duration_seconds'];
    final rpe = set['rpe'];

    final parts = <String>[];
    if (reps is int) {
      parts.add('$reps reps');
    }
    if (weight is num && weight.isFinite) {
      final formatted = weight == weight.roundToDouble()
          ? '${weight.toInt()}'
          : '$weight';
      parts.add('$formatted kg');
    }
    if (duration is int) {
      parts.add('$duration s');
    }
    if (rpe is int) {
      parts.add('RPE $rpe');
    }

    final summary = parts.isEmpty ? 'No metrics recorded' : parts.join(' · ');

    return Row(
      children: [
        SizedBox(
          width: 56,
          child: Text(
            setNumber is int ? 'Set $setNumber' : 'Set',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            summary,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: parts.isEmpty
                  ? theme.colorScheme.onSurface.withValues(alpha: 0.55)
                  : null,
            ),
          ),
        ),
      ],
    );
  }

  List<_ExerciseSetGroup> _groupSetsByExercise(
    List<Map<String, dynamic>> sets,
  ) {
    final groups = <String, _ExerciseSetGroup>{};
    for (final set in sets) {
      final rawName = set['exercise_name'];
      final exerciseId = set['exercise_id'];
      final customId = set['custom_exercise_id'];
      final source = set['source'];
      final isCustom =
          source == 'custom' || set['is_custom'] == true || customId != null;
      final name = rawName is String && rawName.trim().isNotEmpty
          ? rawName.trim()
          : exerciseId is int
          ? 'Exercise #$exerciseId'
          : customId is int
          ? 'Custom exercise #$customId'
          : 'Unknown exercise';
      final key = '${isCustom ? 'c' : 'p'}:${customId ?? exerciseId ?? name}';
      final sourceLabel =
          source == 'custom' || source == 'public'
              ? (source == 'custom' ? 'Custom' : 'Public')
              : (set.containsKey('is_custom') || customId != null
                    ? (isCustom ? 'Custom' : 'Public')
                    : null);

      groups
          .putIfAbsent(
            key,
            () => _ExerciseSetGroup(
              exerciseName: name,
              sourceLabel: sourceLabel,
              sets: [],
            ),
          )
          .sets
          .add(set);
    }
    return groups.values.toList();
  }

  String _resolveWorkoutTitle(Map<String, dynamic> detail) {
    for (final key in const ['workout_name', 'session_name', 'plan_name']) {
      final value = detail[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return 'Completed workout';
  }

  String? _formatDateTime(Object? raw) {
    if (raw is! String || raw.trim().isEmpty) {
      return null;
    }
    final parsed = DateTime.tryParse(raw.trim())?.toLocal();
    if (parsed == null) {
      return null;
    }
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hour = parsed.hour == 0
        ? 12
        : parsed.hour > 12
        ? parsed.hour - 12
        : parsed.hour;
    final minute = parsed.minute.toString().padLeft(2, '0');
    final period = parsed.hour >= 12 ? 'PM' : 'AM';
    return '${months[parsed.month - 1]} ${parsed.day}, ${parsed.year} · '
        '$hour:$minute $period';
  }
}

class _ExerciseSetGroup {
  _ExerciseSetGroup({
    required this.exerciseName,
    required this.sourceLabel,
    required this.sets,
  });

  final String exerciseName;
  final String? sourceLabel;
  final List<Map<String, dynamic>> sets;
}
