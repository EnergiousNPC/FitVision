import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/custom_workout_plan.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import 'custom_plan_builder_screen.dart';
import 'day_workout_screen.dart';

class CustomPlanDetailScreen extends StatefulWidget {
  const CustomPlanDetailScreen({
    super.key,
    required this.planId,
    this.api,
    this.token,
    this.onWorkoutCompleted,
  });

  final int planId;
  final ApiService? api;
  final String? token;
  final Future<void> Function()? onWorkoutCompleted;

  @override
  State<CustomPlanDetailScreen> createState() => _CustomPlanDetailScreenState();
}

class _CustomPlanDetailScreenState extends State<CustomPlanDetailScreen> {
  CustomWorkoutPlan? _plan;
  List<Map<String, dynamic>> _logs = const [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final api = widget.api;
    final token = widget.token;
    if (api == null || token == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Sign in to view this custom routine.';
        });
      }
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        api.getCustomPlan(token, widget.planId),
        api.getWorkoutLogs(token),
      ]);
      if (!mounted) return;
      setState(() {
        _plan = results[0] as CustomWorkoutPlan;
        _logs = results[1] as List<Map<String, dynamic>>;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load custom routine.';
        _isLoading = false;
      });
    }
  }

  bool _isDayCompleted(int? customPlanDayId) {
    if (customPlanDayId == null) return false;
    final now = DateTime.now();
    for (final log in _logs) {
      if (log['custom_plan_day_id'] != customPlanDayId) continue;
      final rawDate = log['logged_at'] ?? log['completed_at'] ?? log['created_at'];
      if (rawDate is! String) continue;
      final parsed = DateTime.tryParse(rawDate)?.toLocal();
      if (parsed != null &&
          parsed.year == now.year &&
          parsed.month == now.month &&
          parsed.day == now.day) {
        return true;
      }
    }
    return false;
  }

  Future<void> _openEdit() async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) => CustomPlanBuilderScreen(
          api: widget.api,
          token: widget.token,
          planId: widget.planId,
        ),
      ),
    );
    if (updated == true && mounted) {
      await _load();
    }
  }

  Future<void> _openDay(CustomPlanDay day) async {
    final completed = _isDayCompleted(day.id);
    final sessionMap = <String, dynamic>{
      'custom_plan_day_id': day.id,
      'day_number': day.dayNumber,
      'focus': day.focus ?? 'Day ${day.dayNumber}',
      'exercises': day.exercises
          .map(
            (ex) => <String, dynamic>{
              'source': ex.source,
              'exercise_id': ex.exerciseId,
              'sets': ex.sets,
              'reps': ex.reps,
              'rest_seconds': ex.restSeconds,
              'exercise': <String, dynamic>{
                'id': ex.exerciseId,
                'name': ex.name,
                'muscle_group': ex.muscleGroup,
                'equipment': ex.equipment ?? 'Bodyweight',
              },
            },
          )
          .toList(),
    };

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => DayWorkoutScreen(
          session: sessionMap,
          api: widget.api,
          token: widget.token,
          planName: _plan?.title,
          scheduledDate: DateTime.now(),
          isCompleted: completed,
        ),
      ),
    );
    if (mounted) {
      await _load();
      await widget.onWorkoutCompleted?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark
        ? AppColors.limeAccent
        : AppColors.limeAccentDark;

    return Scaffold(
      appBar: AppBar(
        title: Text(_plan?.title ?? 'Custom routine'),
        actions: [
          if (_plan != null)
            IconButton(
              tooltip: 'Edit custom plan',
              onPressed: _openEdit,
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _load,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                itemCount: _plan?.days.length ?? 0,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final day = _plan!.days[index];
                  final completed = _isDayCompleted(day.id);
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => _openDay(day),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(
                                  alpha: isDark ? 0.16 : 0.14,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'DAY ${day.dayNumber}',
                                style: theme.textTheme.labelSmall?.copyWith(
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
                                    day.focus?.trim().isNotEmpty == true
                                        ? day.focus!
                                        : 'Day ${day.dayNumber}',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${day.exercises.length} exercise${day.exercises.length == 1 ? '' : 's'}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.68),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (completed)
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: Icon(
                                  Icons.check_circle_rounded,
                                  size: 18,
                                  color: accentColor,
                                ),
                              ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
