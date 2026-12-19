import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../utils/app_colors.dart';

class WorkoutHistoryScreen extends StatefulWidget {
  const WorkoutHistoryScreen({super.key, this.api, this.token});

  final ApiService? api;
  final String? token;

  @override
  State<WorkoutHistoryScreen> createState() => _WorkoutHistoryScreenState();
}

class _WorkoutHistoryScreenState extends State<WorkoutHistoryScreen> {
  List<Map<String, dynamic>> _logs = const [];
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.api != null && widget.token != null) {
      unawaited(_loadHistory());
    }
  }

  Future<void> _loadHistory() async {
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
      final logs = await api.getWorkoutLogs(token);
      if (mounted) {
        setState(() => _logs = logs);
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Failed to load workout history.');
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
        title: const Text('Workout history'),
        actions: [
          if (authenticated)
            IconButton(
              tooltip: 'Refresh',
              onPressed: _isLoading ? null : _loadHistory,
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

    if (!authenticated) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Sign in to view your completed workouts.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
        ),
      );
    }

    if (_isLoading && _logs.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _logs.isEmpty) {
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
                  onPressed: _loadHistory,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_logs.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadHistory,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 64),
            Icon(Icons.history_rounded, size: 52, color: accentColor),
            const SizedBox(height: 16),
            Text(
              'No completed workouts yet',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Finish a workout session to see your history here.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadHistory,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        itemCount: _logs.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: _WorkoutHistoryCard(
                log: _logs[index],
                accentColor: accentColor,
                isDark: isDark,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _WorkoutHistoryCard extends StatelessWidget {
  const _WorkoutHistoryCard({
    required this.log,
    required this.accentColor,
    required this.isDark,
  });

  final Map<String, dynamic> log;
  final Color accentColor;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = _resolveTitle(log);
    final dateText = _formatDate(log['completed_at'] ?? log['created_at']);
    final durationText = _formatDuration(log);
    final exerciseCountText = _formatExerciseCount(log);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: isDark ? 0.16 : 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.check_circle_outline_rounded,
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
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (dateText != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      dateText,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                  ],
                  if (durationText != null || exerciseCountText != null) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (durationText != null)
                          _HistoryMetaTag(
                            icon: Icons.schedule_rounded,
                            label: durationText,
                            isDark: isDark,
                          ),
                        if (exerciseCountText != null)
                          _HistoryMetaTag(
                            icon: Icons.fitness_center_outlined,
                            label: exerciseCountText,
                            isDark: isDark,
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _resolveTitle(Map<String, dynamic> log) {
    final candidates = [
      log['workout_name'],
      log['focus'],
      log['title'],
      log['name'],
    ];
    for (final candidate in candidates) {
      if (candidate is String && candidate.trim().isNotEmpty) {
        return candidate.trim();
      }
    }
    return 'Completed Workout';
  }

  String? _formatDate(Object? rawDate) {
    if (rawDate is! String || rawDate.trim().isEmpty) {
      return null;
    }
    final parsed = DateTime.tryParse(rawDate.trim());
    if (parsed == null) {
      return rawDate.trim();
    }
    final local = parsed.toLocal();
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
    final month = months[local.month - 1];
    return '$month ${local.day}, ${local.year}';
  }

  String? _formatDuration(Map<String, dynamic> log) {
    final minutes = log['duration_minutes'];
    if (minutes is num && minutes > 0) {
      return '${minutes.round()} min';
    }
    final seconds = log['duration_seconds'];
    if (seconds is num && seconds > 0) {
      final mins = (seconds / 60).round();
      return mins > 0 ? '$mins min' : '${seconds.round()}s';
    }
    return null;
  }

  String? _formatExerciseCount(Map<String, dynamic> log) {
    final exercises = log['exercises'];
    if (exercises is List && exercises.isNotEmpty) {
      final count = exercises.length;
      return '$count exercise${count == 1 ? '' : 's'}';
    }
    final count = log['exercise_count'];
    if (count is int && count > 0) {
      return '$count exercise${count == 1 ? '' : 's'}';
    }
    return null;
  }
}

class _HistoryMetaTag extends StatelessWidget {
  const _HistoryMetaTag({
    required this.icon,
    required this.label,
    required this.isDark,
  });

  final IconData icon;
  final String label;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface.withValues(
          alpha: isDark ? 0.1 : 0.06,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 13,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.78),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
