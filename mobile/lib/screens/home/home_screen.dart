import 'dart:async';

import 'package:flutter/material.dart';

import '../profile/fitness_profile_screen.dart';
import '../exercises/exercise_library_screen.dart';
import '../workouts/workout_session_screen.dart';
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('FitVision'),
        actions: [
          IconButton(
            tooltip: 'Profile',
            onPressed: _openProfile,
            icon: const Icon(Icons.account_circle_outlined),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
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
    final displayName = widget.username ?? 'Alex';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Good to see you, $displayName',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Ready to make today count?',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileSummary(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 350;
            final metrics = [
              const _ProfileMetric(label: 'Weight', value: '72 kg'),
              const _ProfileMetric(label: 'Height', value: '175 cm'),
              const _ProfileMetric(label: 'Goal', value: 'Build muscle'),
            ];

            if (compact) {
              return Wrap(spacing: 20, runSpacing: 12, children: metrics);
            }

            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: metrics,
            );
          },
        ),
      ),
    );
  }

  Widget _buildTodayWorkout(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      color: colorScheme.primary,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Icon(Icons.bolt_rounded, color: colorScheme.secondary),
                Text(
                  "TODAY'S WORKOUT",
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colorScheme.secondary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Upper Body Strength',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: colorScheme.onPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '4 exercises  |  About 35 min',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onPrimary.withValues(alpha: 0.8),
              ),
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
    return Card(
      key: _weeklyActivityKey,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Weekly activity',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '3 of 5 workouts completed',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: const LinearProgressIndicator(value: 0.6, minHeight: 8),
            ),
            const SizedBox(height: 16),
            Row(
              children: const [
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
                  if (sessions is List)
                    for (final session in sessions)
                      if (session is Map<String, dynamic>)
                        _buildWorkoutSession(context, session),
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
    final exercises = session['exercises'];
    final dayNumber = session['day_number'];
    final focus = session['focus'] as String? ?? 'Workout';

    return Card(
      child: ExpansionTile(
        title: Text('Day $dayNumber - $focus'),
        children: [
          if (exercises is List)
            for (final item in exercises)
              if (item is Map<String, dynamic>)
                _buildWorkoutExercise(context, item),
          if (exercises is! List || exercises.isEmpty)
            const ListTile(
              title: Text('No matching exercises in the catalogue.'),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              onPressed: () => _startWorkout(session),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Start Workout'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkoutExercise(
    BuildContext context,
    Map<String, dynamic> item,
  ) {
    final exercise = item['exercise'];
    final name = exercise is Map<String, dynamic>
        ? exercise['name'] as String? ?? 'Exercise'
        : 'Exercise';
    final sets = item['sets'];
    final reps = item['reps'];

    return ListTile(
      title: Text(name),
      subtitle: Text('$sets sets x $reps reps'),
    );
  }
}

class _ProfileMetric extends StatelessWidget {
  const _ProfileMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
          ),
        ),
        const SizedBox(height: 4),
        Text(value, style: theme.textTheme.titleMedium),
      ],
    );
  }
}

class _ActivityDay extends StatelessWidget {
  const _ActivityDay({required this.label, required this.completed});

  final String label;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: completed
                ? colorScheme.secondary
                : colorScheme.surfaceContainerHighest,
            shape: BoxShape.circle,
          ),
          child: Icon(
            completed ? Icons.check_rounded : Icons.remove_rounded,
            size: 17,
            color: completed
                ? AppColors.deepNavy
                : colorScheme.onSurface.withValues(alpha: 0.45),
          ),
        ),
        const SizedBox(height: 5),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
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
              Icon(icon, color: theme.colorScheme.secondary),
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
                  const SizedBox(height: 3),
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
