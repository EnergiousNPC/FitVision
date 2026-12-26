import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/custom_workout_plan.dart';
import '../profile/fitness_profile_screen.dart';
import '../exercises/exercise_library_screen.dart';
import '../progress/workout_history_screen.dart';
import '../workouts/custom_plan_builder_screen.dart';
import '../workouts/custom_plan_detail_screen.dart';
import '../workouts/day_workout_screen.dart';
import '../progress/progress_screen.dart';
import '../workouts/weekly_workout_schedule.dart';
import '../../utils/app_colors.dart';
import '../../services/api_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.api, this.token, this.username});

  final ApiService? api;
  final String? token;
  final String? username;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedDestination = 0;
  Map<String, dynamic>? _workoutPlan;
  String? _planError;
  bool _isPlanLoading = false;
  List<CustomWorkoutPlanSummary> _customPlans = const [];
  List<Map<String, dynamic>> _workoutLogs = const [];
  bool _isCustomPlansLoading = false;
  String? _customPlansError;
  bool _showCustomRoutine = false;
  bool _isExitDialogOpen = false;

  @override
  void initState() {
    super.initState();
    if (widget.api != null && widget.token != null) {
      unawaited(_loadLatestPlan());
      unawaited(_loadCustomPlans());
      unawaited(_loadWorkoutLogs());
    }
  }

  static const _destinations = [
    NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
    NavigationDestination(
      icon: Icon(Icons.fitness_center_outlined),
      label: 'Workouts',
    ),
    NavigationDestination(
      icon: Icon(Icons.sports_gymnastics_outlined),
      label: 'Exercises',
    ),
    NavigationDestination(
      icon: Icon(Icons.insights_outlined),
      label: 'Progress',
    ),
    NavigationDestination(
      icon: Icon(Icons.person_outline_rounded),
      label: 'Profile',
    ),
  ];

  void _openDestination(int index) {
    if (index == 4) {
      _openProfile();
      return;
    }
    setState(() {
      _selectedDestination = index;
    });
    if (index == 1 && !_isPlanLoading) {
      unawaited(_loadLatestPlan());
    }
  }

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) =>
            FitnessProfileScreen(api: widget.api, token: widget.token),
      ),
    );
  }

  Future<void> _loadLatestPlan() async {
    final api = widget.api;
    final token = widget.token;
    if (api == null || token == null) {
      return;
    }

    setState(() {
      _isPlanLoading = true;
      _planError = null;
    });
    try {
      final plans = await api.getPlans(token);
      if (plans.isEmpty) {
        if (mounted) {
          setState(() => _workoutPlan = null);
        }
        return;
      }

      final planId = plans.first['id'];
      if (planId is! int) {
        throw const ApiException('The saved workout plan has an invalid ID.');
      }
      final plan = await api.getPlan(token, planId);
      if (mounted) {
        setState(() => _workoutPlan = plan);
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _planError = error.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isPlanLoading = false);
      }
    }
  }

  Future<void> _loadCustomPlans() async {
    final api = widget.api;
    final token = widget.token;
    if (api == null || token == null) {
      return;
    }

    setState(() {
      _isCustomPlansLoading = true;
      _customPlansError = null;
    });
    try {
      final plans = await api.getCustomPlans(token);
      if (mounted) {
        setState(() => _customPlans = plans);
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _customPlansError = error.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _customPlansError = 'Failed to load custom routines.');
      }
    } finally {
      if (mounted) {
        setState(() => _isCustomPlansLoading = false);
      }
    }
  }

  Future<void> _openCustomPlanBuilder({int? planId}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) => CustomPlanBuilderScreen(
          api: widget.api,
          token: widget.token,
          planId: planId,
        ),
      ),
    );
    if (saved == true && mounted) {
      await _loadCustomPlans();
    }
  }

  Future<void> _deleteCustomPlan(CustomWorkoutPlanSummary plan) async {
    final api = widget.api;
    final token = widget.token;
    if (api == null || token == null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete custom plan?'),
        content: Text('Delete "${plan.title}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    try {
      await api.deleteCustomPlan(token, plan.id);
      if (mounted) {
        await _loadCustomPlans();
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  Future<void> _generateWorkoutPlan() async {
    final api = widget.api;
    final token = widget.token;
    if (api == null || token == null) {
      return;
    }

    setState(() {
      _isPlanLoading = true;
      _planError = null;
    });
    try {
      final plan = await api.generatePlan(token);
      if (mounted) {
        setState(() {
          _workoutPlan = plan;
          _selectedDestination = 1;
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _planError = error.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isPlanLoading = false);
      }
    }
  }

  void _openProgress() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) =>
            WorkoutHistoryScreen(api: widget.api, token: widget.token),
      ),
    );
  }

  Future<void> _loadWorkoutLogs() async {
    final api = widget.api;
    final token = widget.token;
    if (api == null || token == null) {
      return;
    }
    try {
      final logs = await api.getWorkoutLogs(token);
      if (mounted) {
        setState(() => _workoutLogs = logs);
      }
    } on ApiException {
      // Keep schedule non-blocking if logs fail to load.
    }
  }

  DateTime _scheduledDateForDayNumber(int dayNumber) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    return monday.add(Duration(days: dayNumber - 1));
  }

  bool _isSessionCompletedOnDate(int? planSessionId, DateTime scheduledDate) {
    if (planSessionId == null) return false;
    for (final log in _workoutLogs) {
      if (log['plan_session_id'] != planSessionId) continue;
      final rawDate =
          log['logged_at'] ?? log['completed_at'] ?? log['created_at'];
      if (rawDate is! String) continue;
      final parsed = DateTime.tryParse(rawDate)?.toLocal();
      if (parsed != null &&
          parsed.year == scheduledDate.year &&
          parsed.month == scheduledDate.month &&
          parsed.day == scheduledDate.day) {
        return true;
      }
    }
    return false;
  }

  Future<void> _openDayWorkout(
    BuildContext context,
    Map<String, dynamic> session, {
    DateTime? scheduledDate,
  }) async {
    final dayNumber = session['day_number'] is int
        ? session['day_number'] as int
        : 1;
    final resolvedDate = scheduledDate ?? _scheduledDateForDayNumber(dayNumber);
    final sessionId = session['id'] is int ? session['id'] as int : null;
    final isCompleted = _isSessionCompletedOnDate(sessionId, resolvedDate);

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => DayWorkoutScreen(
          session: session,
          api: widget.api,
          token: widget.token,
          planName: _workoutPlan?['name'] as String?,
          scheduledDate: resolvedDate,
          isCompleted: isCompleted,
        ),
      ),
    );
    if (mounted) {
      await _loadWorkoutLogs();
    }
  }

  Future<void> _handleBackPress() async {
    if (_selectedDestination != 0) {
      setState(() {
        _selectedDestination = 0;
      });
      return;
    }

    if (_isExitDialogOpen) {
      return;
    }

    _isExitDialogOpen = true;
    try {
      final shouldExit = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Exit FitVision?'),
            content: const Text('Are you sure you want to exit the app?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Stay'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Exit'),
              ),
            ],
          );
        },
      );

      if (shouldExit == true && mounted) {
        await SystemNavigator.pop();
      }
    } finally {
      _isExitDialogOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          return;
        }
        unawaited(_handleBackPress());
      },
      child: Scaffold(
        body: SafeArea(
          child: _selectedDestination == 0
              ? _buildDashboard(context)
              : _selectedDestination == 3
              ? ProgressScreen(api: widget.api, token: widget.token)
              : _buildComingSoon(context),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedDestination,
          labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
          destinations: _destinations,
          onDestinationSelected: _openDestination,
        ),
      ),
    );
  }

  Widget _buildDashboard(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = constraints.maxWidth < 360 ? 16.0 : 24.0;

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            20,
            horizontalPadding,
            28,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildWelcome(context),
                  const SizedBox(height: 20),
                  _buildProfileSummary(context),
                  const SizedBox(height: 20),
                  _buildTodayWorkout(context),
                  const SizedBox(height: 20),
                  _buildWeeklyActivity(context),
                  const SizedBox(height: 24),
                  Text(
                    'Quick access',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildQuickAccess(context, constraints.maxWidth),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildWelcome(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final displayName = widget.username ?? 'Alex';
    final accentColor = isDark
        ? AppColors.limeAccent
        : AppColors.limeAccentDark;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: isDark ? 0.16 : 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'DAILY OVERVIEW',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Good to see you, $displayName',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Ready to make today count?',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.68),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        InkWell(
          onTap: _openProfile,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.colorScheme.outline),
            ),
            child: Icon(
              Icons.person_outline_rounded,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileSummary(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.tune_rounded)),
        title: const Text('Fitness profile'),
        subtitle: const Text(
          'Set your goals, equipment, and training schedule.',
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: _openProfile,
      ),
    );
  }

  Map<String, dynamic>? get _firstPlanSession {
    final sessions = _workoutPlan?['sessions'];
    if (sessions is! List) return null;
    for (final session in sessions) {
      if (session is Map<String, dynamic>) return session;
    }
    return null;
  }

  Widget _buildTodayWorkout(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.darkSurface : AppColors.charcoalInk;
    final borderColor = isDark
        ? AppColors.limeAccent.withValues(alpha: 0.35)
        : AppColors.charcoalInk;
    final session = _firstPlanSession;
    final rawExercises = session?['exercises'];
    final exerciseCount = rawExercises is List
        ? rawExercises.whereType<Map<String, dynamic>>().length
        : 0;
    final focus = session?['focus'] is String
        ? session!['focus'] as String
        : 'No workout plan yet';

    return Card(
      color: cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.bolt_rounded,
                  size: 18,
                  color: AppColors.limeAccent,
                ),
                const SizedBox(width: 8),
                Text(
                  'NEXT WORKOUT',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.limeAccent,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              focus,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: AppColors.white,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              session == null
                  ? 'Generate a plan to get your personalized workouts.'
                  : '$exerciseCount exercises in your next session',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.white.withValues(alpha: 0.8),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: session == null
                  ? () => _openDestination(1)
                  : () => _openDayWorkout(context, session),
              icon: Icon(
                session == null
                    ? Icons.calendar_month_outlined
                    : Icons.play_arrow_rounded,
              ),
              label: Text(
                session == null ? 'View workout plans' : 'View workout',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyActivity(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Weekly activity',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Workout history and session totals are available in Progress.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.68),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _openProgress,
                icon: const Icon(Icons.insights_outlined),
                label: const Text('Workout History'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAccess(BuildContext context, double availableWidth) {
    final crossAxisCount = availableWidth >= 640 ? 3 : 2;
    final aspectRatio = availableWidth < 360 ? 1.05 : 1.35;

    return GridView.count(
      crossAxisCount: crossAxisCount,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: aspectRatio,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _QuickAccessCard(
          title: 'Exercises',
          subtitle: 'Browse movements',
          icon: Icons.sports_gymnastics_outlined,
          onTap: () => _openDestination(2),
        ),
        _QuickAccessCard(
          title: 'Workout plan',
          subtitle: 'View your schedule',
          icon: Icons.calendar_month_outlined,
          onTap: () => _openDestination(1),
        ),
        _QuickAccessCard(
          title: 'Workout History',
          subtitle: 'Review completed workouts',
          icon: Icons.insights_outlined,
          onTap: _openProgress,
        ),
      ],
    );
  }

  Widget _buildComingSoon(BuildContext context) {
    if (_selectedDestination == 1) {
      return _buildWorkoutPlans(context);
    }
    if (_selectedDestination == 2) {
      return ExerciseLibraryScreen(api: widget.api, token: widget.token);
    }

    final destination = _destinations[_selectedDestination];
    final descriptions = {
      1: 'Your workout plan will appear here.',
      2: 'The exercise library is coming soon.',
      4: 'Your profile details will appear here.',
    };

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              destination.icon is Icon ? (destination.icon as Icon).icon : null,
              size: 48,
              color: Theme.of(context).colorScheme.secondary,
            ),
            const SizedBox(height: 16),
            Text(
              destination.label,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              descriptions[_selectedDestination] ?? 'Coming soon.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWorkoutPlans(BuildContext context) {
    final theme = Theme.of(context);
    final authenticated = widget.api != null && widget.token != null;
    final rawSessions = _workoutPlan?['sessions'];
    final sessions = rawSessions is List
        ? rawSessions.whereType<Map<String, dynamic>>().toList()
        : <Map<String, dynamic>>[];
    final planName = _workoutPlan?['name'] is String
        ? _workoutPlan!['name'] as String
        : 'Personal workout plan';

    return SafeArea(
      top: false,
      child: RefreshIndicator(
        onRefresh: _loadLatestPlan,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Weekly workout schedule',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Browse your recurring Monday–Sunday training plan. '
                    'Sessions repeat every week and are not date-specific '
                    'appointments.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 18),
                  if (authenticated) ...[
                    FilledButton.icon(
                      onPressed: _isPlanLoading ? null : _generateWorkoutPlan,
                      icon: _isPlanLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.auto_awesome_outlined),
                      label: Text(
                        _isPlanLoading
                            ? 'Loading plan...'
                            : 'Generate a New Plan',
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => _openCustomPlanBuilder(),
                      icon: const Icon(Icons.edit_note_rounded),
                      label: const Text('Create a Custom Workout'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () =>
                                setState(() => _showCustomRoutine = false),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: !_showCustomRoutine
                                  ? theme.colorScheme.primary.withValues(
                                      alpha: 0.16,
                                    )
                                  : null,
                            ),
                            child: const Text('See Your Generated Routine'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () =>
                                setState(() => _showCustomRoutine = true),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: _showCustomRoutine
                                  ? theme.colorScheme.primary.withValues(
                                      alpha: 0.16,
                                    )
                                  : null,
                            ),
                            child: const Text('See Your Custom Routine'),
                          ),
                        ),
                      ],
                    ),
                    if (_showCustomRoutine) ...[
                      const SizedBox(height: 20),
                      if (_isCustomPlansLoading && _customPlans.isEmpty)
                        const Center(child: CircularProgressIndicator())
                      else if (_customPlansError != null &&
                          _customPlans.isEmpty)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _customPlansError!,
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                            TextButton.icon(
                              onPressed: _loadCustomPlans,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text(
                                'Retry loading custom routines',
                              ),
                            ),
                          ],
                        )
                      else if (_customPlans.isEmpty)
                        const Text(
                          'No custom routines yet. Tap "Create a Custom Workout" to build one.',
                        )
                      else
                        for (var i = 0; i < _customPlans.length; i++) ...[
                          Card(
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              title: Text(
                                _customPlans[i].title,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                '${_customPlans[i].dayCount} day${_customPlans[i].dayCount == 1 ? '' : 's'}',
                              ),
                              trailing: IconButton(
                                tooltip: 'Delete custom plan',
                                onPressed: () =>
                                    _deleteCustomPlan(_customPlans[i]),
                                icon: const Icon(Icons.delete_outline_rounded),
                              ),
                              onTap: () {
                                Navigator.of(context).push<void>(
                                  MaterialPageRoute<void>(
                                    builder: (context) =>
                                        CustomPlanDetailScreen(
                                          planId: _customPlans[i].id,
                                          api: widget.api,
                                          token: widget.token,
                                          onWorkoutCompleted: _loadWorkoutLogs,
                                        ),
                                  ),
                                );
                              },
                            ),
                          ),
                          if (i < _customPlans.length - 1)
                            const SizedBox(height: 10),
                        ],
                    ],
                  ] else
                    const Text(
                      'Sign in to generate and save a weekly workout plan.',
                    ),
                  if (_planError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _planError!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                    if (authenticated)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _isPlanLoading ? null : _loadLatestPlan,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Retry loading schedule'),
                        ),
                      ),
                  ],
                  if (!_showCustomRoutine && _workoutPlan != null) ...[
                    const SizedBox(height: 20),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              planName,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (_workoutPlan!['ai_explanation'] is String)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  _workoutPlan!['ai_explanation'] as String,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    WeeklyWorkoutSchedule(
                      planName: planName,
                      sessions: sessions,
                      onStartWorkout: authenticated
                          ? (session, scheduledDate) => _openDayWorkout(
                              context,
                              session,
                              scheduledDate: scheduledDate,
                            )
                          : null,
                    ),
                  ] else if (!_isPlanLoading && _planError == null) ...[
                    const SizedBox(height: 20),
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'No saved weekly plan yet. Generate one from your '
                          'profile to add workouts to this schedule.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickAccessCard extends StatelessWidget {
  const _QuickAccessCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark
        ? AppColors.limeAccent
        : AppColors.limeAccentDark;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(
                        alpha: isDark ? 0.16 : 0.14,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 20, color: accentColor),
                  ),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.35),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(
                        alpha: 0.65,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
