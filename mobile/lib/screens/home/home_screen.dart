import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../profile/fitness_profile_screen.dart';
import '../exercises/exercise_library_screen.dart';
import '../workouts/day_workout_screen.dart';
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
  final _weeklyActivityKey = GlobalKey();
  int _selectedDestination = 0;
  Map<String, dynamic>? _workoutPlan;
  String? _planError;
  bool _isPlanLoading = false;
  bool _isExitDialogOpen = false;

  @override
  void initState() {
    super.initState();
    if (widget.api != null && widget.token != null) {
      unawaited(_loadLatestPlan());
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
      icon: Icon(Icons.person_outline_rounded),
      label: 'Profile',
    ),
  ];

  void _openDestination(int index) {
    if (index == 3) {
      _openProfile();
      return;
    }
    setState(() {
      _selectedDestination = index;
    });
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

  Future<void> _startWorkout(Map<String, dynamic> session) async {
    final api = widget.api;
    final token = widget.token;
    if (api == null || token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to record a workout.')),
      );
      return;
    }

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) =>
            WorkoutSessionScreen(api: api, token: token, session: session),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Workout logged successfully.')),
      );
    }
  }

  void _openProgress() {
    setState(() {
      _selectedDestination = 0;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _weeklyActivityKey.currentContext;
      if (context != null) {
        Scrollable.ensureVisible(
          context,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    });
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
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.65);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        'Profile snapshot',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      _SampleBadge(isDark: isDark),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: _openProfile,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Edit'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 340;
                final metrics = [
                  _ProfileMetric(
                    icon: Icons.monitor_weight_outlined,
                    label: 'Weight',
                    value: '72 kg',
                    mutedColor: muted,
                  ),
                  _ProfileMetric(
                    icon: Icons.height_rounded,
                    label: 'Height',
                    value: '175 cm',
                    mutedColor: muted,
                  ),
                  _ProfileMetric(
                    icon: Icons.flag_outlined,
                    label: 'Goal',
                    value: 'Build muscle',
                    mutedColor: muted,
                  ),
                ];

                if (compact) {
                  return Wrap(spacing: 12, runSpacing: 12, children: metrics);
                }

                return Row(
                  children: [
                    Expanded(child: metrics[0]),
                    const SizedBox(width: 10),
                    Expanded(child: metrics[1]),
                    const SizedBox(width: 10),
                    Expanded(child: metrics[2]),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTodayWorkout(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.darkSurface : AppColors.charcoalInk;
    final borderColor = isDark
        ? AppColors.limeAccent.withValues(alpha: 0.35)
        : AppColors.charcoalInk;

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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      const Icon(
                        Icons.bolt_rounded,
                        size: 18,
                        color: AppColors.limeAccent,
                      ),
                      Text(
                        "TODAY'S WORKOUT",
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: AppColors.limeAccent,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Preview',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.white.withValues(alpha: 0.85),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Upper Body Strength',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: AppColors.white,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                _WorkoutMetaChip(
                  icon: Icons.fitness_center_outlined,
                  label: '4 exercises',
                ),
                _WorkoutMetaChip(
                  icon: Icons.schedule_rounded,
                  label: 'About 35 min',
                ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Workout preview only. Tracking is coming soon.',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Start workout'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyActivity(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark
        ? AppColors.limeAccent
        : AppColors.limeAccentDark;

    return Card(
      key: _weeklyActivityKey,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        'Weekly activity',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      _SampleBadge(isDark: isDark),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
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
                    '3 / 5',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '3 of 5 workouts completed',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.68),
              ),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: 0.6,
                minHeight: 8,
                backgroundColor: theme.colorScheme.outline.withValues(
                  alpha: 0.45,
                ),
                valueColor: AlwaysStoppedAnimation<Color>(accentColor),
              ),
            ),
            const SizedBox(height: 16),
            const Row(
              children: [
                Expanded(
                  child: Center(
                    child: _ActivityDay(label: 'M', completed: true),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: _ActivityDay(label: 'T', completed: true),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: _ActivityDay(label: 'W', completed: false),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: _ActivityDay(label: 'T', completed: true),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: _ActivityDay(label: 'F', completed: false),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: _ActivityDay(label: 'S', completed: false),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: _ActivityDay(label: 'S', completed: false),
                  ),
                ),
              ],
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
          title: 'Progress',
          subtitle: 'Review this week',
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
      3: 'Your profile details will appear here.',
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
    final sessions = _workoutPlan?['sessions'];

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Weekly workout plan',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Plans are generated from your fitness profile using '
                  'transparent workout rules.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 18),
                if (authenticated)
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
                          : _workoutPlan == null
                          ? 'Generate weekly plan'
                          : 'Generate a new plan',
                    ),
                  )
                else
                  const Text(
                    'Sign in to generate and save a weekly workout plan.',
                  ),
                if (_planError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _planError!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
                if (_workoutPlan != null) ...[
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _workoutPlan!['name'] as String? ??
                                'Personal workout plan',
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
                  if (sessions is List) ...[
                    const SizedBox(height: 16),
                    for (var i = 0; i < sessions.length; i++)
                      if (sessions[i] is Map<String, dynamic>) ...[
                        _buildWorkoutSession(
                          context,
                          sessions[i] as Map<String, dynamic>,
                        ),
                        if (i < sessions.length - 1) const SizedBox(height: 12),
                      ],
                  ],
                ] else if (!_isPlanLoading && _planError == null) ...[
                  const SizedBox(height: 20),
                  const Text(
                    'No saved weekly plan yet. Generate one from your profile.',
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWorkoutSession(
    BuildContext context,
    Map<String, dynamic> session,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark
        ? AppColors.limeAccent
        : AppColors.limeAccentDark;

    final exercises = session['exercises'];
    final exerciseCount = exercises is List
        ? exercises.whereType<Map<String, dynamic>>().length
        : 0;
    final dayNumber = session['day_number'] ?? '';
    final focus = session['focus'] as String? ?? 'Workout';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => DayWorkoutScreen(
                session: session,
                api: widget.api,
                token: widget.token,
              ),
            ),
          );
        },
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
                  color: accentColor.withValues(alpha: isDark ? 0.16 : 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'DAY $dayNumber',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      focus,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$exerciseCount exercise${exerciseCount == 1 ? '' : 's'}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.68,
                        ),
                      ),
                    ),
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
}

class _SampleBadge extends StatelessWidget {
  const _SampleBadge({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface.withValues(
          alpha: isDark ? 0.1 : 0.06,
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        'Sample',
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _WorkoutMetaChip extends StatelessWidget {
  const _WorkoutMetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.white.withValues(alpha: 0.75)),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.white.withValues(alpha: 0.82),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _ProfileMetric extends StatelessWidget {
  const _ProfileMetric({
    required this.icon,
    required this.label,
    required this.value,
    required this.mutedColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color mutedColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkInputFill : AppColors.lightInputFill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: mutedColor),
              const SizedBox(width: 5),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(color: mutedColor),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityDay extends StatelessWidget {
  const _ActivityDay({required this.label, required this.completed});

  final String label;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final activeBg = isDark ? AppColors.limeAccent : AppColors.limeAccentDark;

    return Column(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: completed ? activeBg : Colors.transparent,
            shape: BoxShape.circle,
            border: completed
                ? null
                : Border.all(color: colorScheme.outline, width: 1.2),
          ),
          child: Icon(
            completed ? Icons.check_rounded : Icons.remove_rounded,
            size: 16,
            color: completed
                ? AppColors.charcoalInk
                : colorScheme.onSurface.withValues(alpha: 0.4),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: completed ? FontWeight.w800 : FontWeight.w500,
            color: completed
                ? colorScheme.onSurface
                : colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
      ],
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
