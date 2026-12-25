import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import 'body_weight_screen.dart';

int calculateWeeklyWorkoutCount(
  List<Map<String, dynamic>> logs, {
  DateTime? now,
}) {
  final localNow = (now ?? DateTime.now()).toLocal();
  final start = DateTime(
    localNow.year,
    localNow.month,
    localNow.day - (localNow.weekday - DateTime.monday),
  );
  final end = DateTime(start.year, start.month, start.day + 7);

  var count = 0;
  for (final log in logs) {
    final date = _parseLocalDate(log['logged_at']);
    if (date != null && !date.isBefore(start) && date.isBefore(end)) {
      count++;
    }
  }
  return count;
}

int calculateTotalWorkoutMinutes(List<Map<String, dynamic>> logs) {
  var total = 0;
  for (final log in logs) {
    final duration = log['duration_minutes'];
    if (duration is int && duration >= 0) {
      total += duration;
    } else if (duration is num && duration.isFinite && duration >= 0) {
      total += duration.round();
    }
  }
  return total;
}

double calculateTrainingVolume(List<Map<String, dynamic>> logs) {
  var total = 0.0;
  for (final log in logs) {
    final sets = log['sets'];
    if (sets is! List) continue;
    for (final set in sets) {
      if (set is! Map) continue;
      final reps = set['reps_completed'];
      final weight = set['weight_kg'];
      final validReps = reps is num && reps.isFinite && reps > 0;
      final validWeight = weight is num && weight.isFinite && weight >= 0;
      if (validReps && validWeight) {
        total += reps.toDouble() * weight.toDouble();
      }
    }
  }
  return total;
}

class WeightPoint {
  const WeightPoint(this.date, this.weight, {this.workoutId});

  final DateTime date;
  final double weight;
  final int? workoutId;
}

/// Uses the heaviest positive finite recorded set weight per exercise/workout.
/// The log schema does not distinguish working sets from warm-up sets.
Map<String, List<WeightPoint>> calculateExerciseWeightProgression(
  List<Map<String, dynamic>> logs,
) {
  final groups = <String, List<WeightPoint>>{};
  for (final log in logs) {
    final date = _parseLocalDate(log['logged_at']);
    final sets = log['sets'];
    if (date == null || sets is! List) continue;
    final workoutWeights = <String, double>{};
    for (final set in sets) {
      if (set is! Map) continue;
      final weight = set['weight_kg'];
      if (weight is! num || !weight.isFinite || weight <= 0) {
        continue;
      }
      final exerciseId = set['exercise_id'];
      final exerciseName = set['exercise_name'];
      final displayName = exerciseName is String && exerciseName.isNotEmpty
          ? exerciseName
          : exerciseId is num
          ? 'Exercise ${exerciseId.toInt()}'
          : 'Unknown exercise';
      final validWeight = weight.toDouble();
      final currentWeight = workoutWeights[displayName];
      if (currentWeight == null || validWeight > currentWeight) {
        workoutWeights[displayName] = validWeight;
      }
    }

    for (final entry in workoutWeights.entries) {
      final points = groups.putIfAbsent(entry.key, () => <WeightPoint>[]);
      points.add(
        WeightPoint(
          date,
          entry.value,
          workoutId: log['id'] is int ? log['id'] as int : null,
        ),
      );
    }
  }

  final result = <String, List<WeightPoint>>{};
  for (final entry in groups.entries) {
    entry.value.sort((a, b) {
      final dateComparison = a.date.compareTo(b.date);
      if (dateComparison != 0) return dateComparison;

      final firstId = a.workoutId;
      final secondId = b.workoutId;
      if (firstId != null || secondId != null) {
        if (firstId == null) return -1;
        if (secondId == null) return 1;
        final idComparison = firstId.compareTo(secondId);
        if (idComparison != 0) return idComparison;
      }
      return a.weight.compareTo(b.weight);
    });
    result[entry.key] = entry.value;
  }
  return result;
}

List<double> calculateWeightTrendXPositions(List<WeightPoint> points) {
  if (points.isEmpty) return [];
  final firstDate = points.first.date;
  final elapsed = points.last.date.difference(firstDate).inMicroseconds;
  if (elapsed <= 0) {
    return List<double>.filled(points.length, 0.5);
  }
  return points
      .map((point) => point.date.difference(firstDate).inMicroseconds / elapsed)
      .toList();
}

DateTime? _parseLocalDate(Object? value) {
  if (value is! String) return null;
  final parsed = DateTime.tryParse(value);
  return parsed?.toLocal();
}

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key, this.api, this.token});

  final ApiService? api;
  final String? token;

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  static const int _detailBatchSize = 5;

  List<Map<String, dynamic>> _logs = [];
  List<Map<String, dynamic>> _detailedLogs = [];
  int _failedDetailCount = 0;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_loadLogs());
  }

  Future<void> _loadLogs() async {
    final api = widget.api;
    final token = widget.token;
    if (api == null || token == null || token.trim().isEmpty) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Sign in to review your workout progress.';
        });
      }
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
      _failedDetailCount = 0;
    });
    try {
      final logs = await api.getWorkoutLogs(token);
      final detailedLogs = <Map<String, dynamic>>[];
      final idsToFetch = <int>[];
      final seenIds = <int>{};

      for (final log in logs) {
        // Reuse inline sets when the API already includes them.
        if (log['sets'] is List) {
          detailedLogs.add(log);
          continue;
        }
        final id = log['id'];
        if (id is int && seenIds.add(id)) {
          idsToFetch.add(id);
        }
      }

      var failedDetailCount = 0;
      for (var i = 0; i < idsToFetch.length; i += _detailBatchSize) {
        final end = i + _detailBatchSize > idsToFetch.length
            ? idsToFetch.length
            : i + _detailBatchSize;
        final batch = idsToFetch.sublist(i, end);
        final results = await Future.wait<Map<String, dynamic>?>(
          batch.map((id) async {
            try {
              return await api.getWorkoutLog(token, id);
            } on ApiException {
              return null;
            }
          }),
        );
        for (final result in results) {
          if (result != null) {
            detailedLogs.add(result);
          } else {
            failedDetailCount++;
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _logs = logs;
        _detailedLogs = detailedLogs;
        _failedDetailCount = failedDetailCount;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _failedDetailCount = 0;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final weeklyCount = calculateWeeklyWorkoutCount(_logs);
    final minutes = calculateTotalWorkoutMinutes(_logs);
    final volume = calculateTrainingVolume(_detailedLogs);
    final trends = calculateExerciseWeightProgression(_detailedLogs);

    return SafeArea(
      top: false,
      child: RefreshIndicator(
        key: const ValueKey('progress-refresh'),
        onRefresh: _loadLogs,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Your progress',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              'Track completed workouts, lifted training volume, and '
              'exercise lifting-weight progression.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              _buildMessage(
                context,
                icon: Icons.cloud_off_outlined,
                message: _error!,
                action: widget.api == null || widget.token == null
                    ? null
                    : TextButton(
                        onPressed: _loadLogs,
                        child: const Text('Try again'),
                      ),
              )
            else ...[
              if (_failedDetailCount > 0) ...[
                _buildPartialLoadNotice(context),
                const SizedBox(height: 16),
              ],
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: 160,
                    child: _ProgressMetric(
                      label: 'This week',
                      value: '$weeklyCount',
                      icon: Icons.calendar_today_outlined,
                    ),
                  ),
                  SizedBox(
                    width: 160,
                    child: _ProgressMetric(
                      label: 'Total minutes',
                      value: '$minutes',
                      icon: Icons.timer_outlined,
                    ),
                  ),
                  SizedBox(
                    width: 160,
                    child: _ProgressMetric(
                      label: 'Training volume',
                      value: '${_formatVolume(volume)} kg',
                      icon: Icons.scale_outlined,
                    ),
                  ),
                  SizedBox(
                    width: 160,
                    child: _ProgressMetric(
                      label: 'Workouts',
                      value: '${_logs.length}',
                      icon: Icons.fitness_center_outlined,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'Training volume',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                'Sum of reps completed x lifted weight used (kg). Bodyweight '
                'sets (0 kg) and missing or invalid values count as 0. '
                'This measures lifted load, not body weight.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 20),
              Text(
                'Exercise lifting-weight progression',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Heaviest lifted weight recorded per exercise in each workout. '
                'This does not track body weight.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              if (trends.isEmpty)
                _buildMessage(
                  context,
                  icon: Icons.show_chart,
                  message: _failedDetailCount > 0
                      ? 'Some workout details could not be loaded. Try again '
                            'to view exercise lifting-weight trends.'
                      : 'Record weighted sets to see exercise lifting-weight '
                            'trends.',
                )
              else
                for (final entry in trends.entries)
                  _WeightTrendCard(name: entry.key, points: entry.value),
              const SizedBox(height: 24),
              Text(
                'Recent workouts',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              if (_logs.isEmpty)
                _buildMessage(
                  context,
                  icon: Icons.event_note_outlined,
                  message: 'Completed workouts will appear here.',
                )
              else
                for (final log in _logs) _buildLogTile(context, log),
              const SizedBox(height: 24),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.monitor_weight_outlined),
                  title: const Text('Body weight tracking'),
                  subtitle: const Text(
                    'Record measurements and view your body weight trend.',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => BodyWeightScreen(
                          api: widget.api,
                          token: widget.token,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPartialLoadNotice(BuildContext context) {
    final theme = Theme.of(context);
    final label = _failedDetailCount == 1
        ? '1 workout'
        : '$_failedDetailCount workouts';
    return Card(
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: theme.colorScheme.onErrorContainer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Details could not be loaded for $label. Training volume '
                'and lifting-weight trends may be incomplete.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onErrorContainer,
                ),
              ),
            ),
            TextButton(
              onPressed: _loadLogs,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogTile(BuildContext context, Map<String, dynamic> log) {
    final timestamp = log['logged_at'];
    final date = timestamp is String ? DateTime.tryParse(timestamp) : null;
    final duration = log['duration_minutes'];
    final notes = log['notes'];
    final subtitle = <String>[
      if (duration is int) '$duration minutes',
      if (notes is String && notes.isNotEmpty) notes,
    ];

    return Card(
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.check_rounded)),
        title: Text(
          date == null
              ? 'Workout completed'
              : 'Workout on ${_formatDate(date.toLocal())}',
        ),
        subtitle: subtitle.isEmpty ? null : Text(subtitle.join(' · ')),
      ),
    );
  }

  Widget _buildMessage(
    BuildContext context, {
    required IconData icon,
    required String message,
    Widget? action,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          Icon(icon, size: 42, color: Theme.of(context).colorScheme.secondary),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          ?action,
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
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
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  String _formatVolume(double volume) {
    if (volume == volume.roundToDouble()) {
      return volume.toInt().toString();
    }
    return volume.toStringAsFixed(1);
  }
}

class _WeightTrendCard extends StatelessWidget {
  const _WeightTrendCard({required this.name, required this.points});

  final String name;
  final List<WeightPoint> points;

  @override
  Widget build(BuildContext context) {
    final latest = points.last.weight;
    final first = points.first.weight;
    final difference = latest - first;
    final differenceLabel =
        '${difference >= 0 ? '+' : ''}${difference.toStringAsFixed(1)} kg';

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
                    name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  differenceLabel,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 140,
              width: double.infinity,
              child: CustomPaint(painter: _WeightTrendPainter(points)),
            ),
            const SizedBox(height: 8),
            Text(
              'Latest lifted: ${_formatWeight(latest)} kg · '
              '${_formatTrendDate(points.first.date)} - '
              '${_formatTrendDate(points.last.date)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  String _formatWeight(double weight) {
    if (weight == weight.roundToDouble()) {
      return weight.toInt().toString();
    }
    return weight.toStringAsFixed(1);
  }

  String _formatTrendDate(DateTime date) {
    return '${date.month}/${date.day}/${date.year}';
  }
}

class _WeightTrendPainter extends CustomPainter {
  _WeightTrendPainter(this.points);

  final List<WeightPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final linePaint = Paint()
      ..color = const Color(0xFF6C63FF)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    final pointPaint = Paint()
      ..color = const Color(0xFF6C63FF)
      ..style = PaintingStyle.fill;
    final gridPaint = Paint()
      ..color = const Color(0x226C63FF)
      ..strokeWidth = 1;

    for (var i = 0; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final weights = points.map((point) => point.weight).toList();
    var minWeight = weights.reduce((a, b) => a < b ? a : b);
    var maxWeight = weights.reduce((a, b) => a > b ? a : b);
    if (minWeight == maxWeight) {
      minWeight -= 1;
      maxWeight += 1;
    }
    final range = maxWeight - minWeight;
    final xPositions = calculateWeightTrendXPositions(points);

    Offset pointAt(int index) {
      final x = size.width * xPositions[index];
      final normalized = (points[index].weight - minWeight) / range;
      final y = size.height - (normalized * size.height);
      return Offset(x, y);
    }

    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final point = pointAt(i);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    canvas.drawPath(path, linePaint);
    for (var i = 0; i < points.length; i++) {
      canvas.drawCircle(pointAt(i), 5, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _WeightTrendPainter oldDelegate) {
    return oldDelegate.points != points;
  }
}

class _ProgressMetric extends StatelessWidget {
  const _ProgressMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.colorScheme.secondary),
            const SizedBox(height: 12),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(label, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
