import 'package:flutter/material.dart';

DateTime calculateCalendarWeekStart(DateTime date, {int weekOffset = 0}) {
  final daysFromMonday = date.weekday - DateTime.monday;
  return DateTime(
    date.year,
    date.month,
    date.day - daysFromMonday + (weekOffset * 7),
  );
}

class WeeklyWorkoutSchedule extends StatefulWidget {
  const WeeklyWorkoutSchedule({
    super.key,
    required this.planName,
    required this.sessions,
    this.onStartWorkout,
  });

  final String planName;
  final List<Map<String, dynamic>> sessions;
  final void Function(Map<String, dynamic> session, DateTime scheduledDate)?
      onStartWorkout;

  @override
  State<WeeklyWorkoutSchedule> createState() => _WeeklyWorkoutScheduleState();
}

class _WeeklyWorkoutScheduleState extends State<WeeklyWorkoutSchedule> {
  static const _weekdayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const _weekdayShortNames = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  final DateTime _today = _dateOnly(DateTime.now());
  late DateTime _selectedDate = _dateOnly(DateTime.now());
  int _weekOffset = 0;

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  DateTime get _weekStart =>
      calculateCalendarWeekStart(_today, weekOffset: _weekOffset);

  List<Map<String, dynamic>> get _validSessions =>
      widget.sessions.where((session) {
        final dayNumber = session['day_number'];
        return dayNumber is int && dayNumber >= 1 && dayNumber <= 7;
      }).toList();

  List<Map<String, dynamic>> get _selectedDaySessions => _validSessions
      .where((session) => session['day_number'] == _selectedDate.weekday)
      .toList();

  void _changeWeek(int offset) {
    setState(() {
      _weekOffset += offset;
      _selectedDate = DateTime(
        _weekStart.year,
        _weekStart.month,
        _weekStart.day + _selectedDate.weekday - 1,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_validSessions.isEmpty) {
      return _buildEmptySchedule(context);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildWeekCalendar(context),
        const SizedBox(height: 16),
        Text(
          '${_weekdayNames[_selectedDate.weekday - 1]}, '
          '${_monthNames[_selectedDate.month - 1]} ${_selectedDate.day}',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          'Recurring weekly workout · repeats every '
          '${_weekdayNames[_selectedDate.weekday - 1]} '
          '(not a date-specific appointment)',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 8),
        if (_selectedDaySessions.isEmpty)
          _buildRestDay(context)
        else
          for (final session in _selectedDaySessions)
            _buildSessionCard(context, session),
      ],
    );
  }

  Widget _buildWeekCalendar(BuildContext context) {
    final theme = Theme.of(context);
    final start = _weekStart;
    final end = DateTime(start.year, start.month, start.day + 6);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  key: const ValueKey('schedule-previous-week'),
                  tooltip: 'Previous week',
                  onPressed: () => _changeWeek(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Text(
                    key: const ValueKey('schedule-week-range'),
                    _weekTitle(start, end),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey('schedule-next-week'),
                  tooltip: 'Next week',
                  onPressed: () => _changeWeek(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            Row(
              children: List.generate(7, (index) {
                final date = DateTime(
                  start.year,
                  start.month,
                  start.day + index,
                );
                final isSelected = _sameDay(date, _selectedDate);
                final isToday = _sameDay(date, _today);
                final colorScheme = theme.colorScheme;

                return Expanded(
                  child: Semantics(
                    button: true,
                    label: [
                      _weekdayNames[index],
                      '${_monthNames[date.month - 1]} ${date.day}',
                      if (isToday) 'Today',
                    ].join(', '),
                    child: InkWell(
                      key: ValueKey('schedule-day-${index + 1}'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => _selectedDate = date),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colorScheme.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: isToday && !isSelected
                              ? Border.all(color: colorScheme.secondary)
                              : null,
                        ),
                        child: Column(
                          children: [
                            Text(
                              _weekdayShortNames[index],
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: isSelected
                                    ? colorScheme.onPrimary
                                    : colorScheme.onSurface,
                                fontWeight: isToday || isSelected
                                    ? FontWeight.w700
                                    : FontWeight.normal,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${date.day}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: isSelected
                                    ? colorScheme.onPrimary
                                    : colorScheme.onSurface,
                                fontWeight: isToday || isSelected
                                    ? FontWeight.w700
                                    : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 8),
            Text(
              'Repeating Monday–Sunday workout plan · not date-specific appointments',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionCard(BuildContext context, Map<String, dynamic> session) {
    final theme = Theme.of(context);
    final focus = session['focus'] is String
        ? session['focus'] as String
        : 'Workout';
    final duration = _sessionDuration(session);
    final exercises = session['exercises'];

    return Card(
      key: ValueKey(
        'schedule-session-${session['id'] ?? session['day_number']}',
      ),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              focus,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.planName,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
            if (duration != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Chip(
                  avatar: const Icon(Icons.timer_outlined, size: 18),
                  label: Text(duration),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
            const Divider(height: 20),
            if (exercises is List && exercises.isNotEmpty)
              for (final item in exercises)
                if (item is Map<String, dynamic>)
                  _buildExercise(item)
                else
                  const ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Exercise details are unavailable.'),
                  )
            else
              const Text('No exercises are listed for this session.'),
            if (widget.onStartWorkout != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => widget.onStartWorkout!(session, _selectedDate),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Start Workout'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildExercise(Map<String, dynamic> item) {
    final exercise = item['exercise'];
    final name = exercise is Map<String, dynamic> && exercise['name'] is String
        ? exercise['name'] as String
        : 'Exercise';
    final sets = item['sets'];
    final reps = item['reps'];
    final durationSeconds = item['duration_seconds'];
    final prescription = <String>[
      if (sets is int && reps is int) '$sets sets x $reps reps',
      if (sets is int && reps is! int) '$sets sets',
      if (durationSeconds is int)
        'Timed set: ${_formatSeconds(durationSeconds)} per set',
    ];

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.fitness_center_outlined),
      title: Text(name),
      subtitle: prescription.isEmpty ? null : Text(prescription.join(' · ')),
    );
  }

  Widget _buildRestDay(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(
              Icons.self_improvement_outlined,
              color: Theme.of(context).colorScheme.secondary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Rest day — no recurring workout scheduled for '
                '${_weekdayNames[_selectedDate.weekday - 1]}s.',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptySchedule(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.calendar_month_outlined,
              size: 42,
              color: Theme.of(context).colorScheme.secondary,
            ),
            const SizedBox(height: 12),
            Text(
              'No workouts are scheduled in this plan yet.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }

  String? _sessionDuration(Map<String, dynamic> session) {
    final minutes = session['duration_minutes'];
    if (minutes is int && minutes > 0) return '$minutes min';

    final seconds = session['duration_seconds'];
    if (seconds is int && seconds > 0) return _formatSeconds(seconds);

    return null;
  }

  String _formatSeconds(int seconds) {
    if (seconds >= 60 && seconds % 60 == 0) {
      return '${seconds ~/ 60} min';
    }
    return '$seconds sec';
  }

  String _weekTitle(DateTime start, DateTime end) {
    final startMonth = _monthNames[start.month - 1];
    final endMonth = _monthNames[end.month - 1];
    if (start.year != end.year) {
      return '$startMonth ${start.day}, ${start.year} - '
          '$endMonth ${end.day}, ${end.year}';
    }
    if (start.month != end.month) {
      return '$startMonth ${start.day} - $endMonth ${end.day}, ${end.year}';
    }
    return '$startMonth ${start.day} - ${end.day}, ${end.year}';
  }

  bool _sameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}
