import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/api_service.dart';

class WorkoutSessionScreen extends StatefulWidget {
  const WorkoutSessionScreen({
    super.key,
    required this.api,
    required this.token,
    required this.session,
  });

  final ApiService api;
  final String token;
  final Map<String, dynamic> session;

  @override
  State<WorkoutSessionScreen> createState() => _WorkoutSessionScreenState();
}

class _WorkoutSessionScreenState extends State<WorkoutSessionScreen> {
  final _durationController = TextEditingController(text: '30');
  final _notesController = TextEditingController();
  final List<_WorkoutExercise> _exercises = [];
  final List<List<_WorkoutSetInput>> _setInputs = [];
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    try {
      final items = widget.session['exercises'];
      if (items is! List) {
        throw const FormatException('This workout has no exercise list.');
      }
      for (final item in items) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('This workout contains invalid data.');
        }
        final exercise = _WorkoutExercise.fromJson(item);
        _exercises.add(exercise);
        _setInputs.add(
          List.generate(
            exercise.sets,
            (_) => _WorkoutSetInput(
              plannedReps: exercise.reps,
              bodyweight: exercise.isBodyweight,
            ),
          ),
        );
      }
      if (_exercises.isEmpty) {
        _error = 'This workout has no exercises to complete.';
      }
    } on FormatException catch (error) {
      _error = error.message;
    }
  }

  @override
  void dispose() {
    _durationController.dispose();
    _notesController.dispose();
    for (final exerciseSets in _setInputs) {
      for (final set in exerciseSets) {
        set.dispose();
      }
    }
    super.dispose();
  }

  Future<void> _completeWorkout() async {
    if (_isSaving) return;

    final duration = int.tryParse(_durationController.text.trim());
    if (duration == null || duration < 1) {
      setState(() => _error = 'Enter a valid workout duration in minutes.');
      return;
    }
    final sets = <Map<String, Object?>>[];
    for (
      var exerciseIndex = 0;
      exerciseIndex < _exercises.length;
      exerciseIndex++
    ) {
      final exercise = _exercises[exerciseIndex];
      for (
        var setIndex = 0;
        setIndex < _setInputs[exerciseIndex].length;
        setIndex++
      ) {
        final input = _setInputs[exerciseIndex][setIndex];
        if (!input.isCompleted) continue;

        final reps = exercise.reps == null
            ? null
            : int.tryParse(input.repsController.text.trim());
        if (exercise.reps != null && (reps == null || reps < 1)) {
          setState(
            () => _error =
                'Enter valid completed reps for ${exercise.name}, '
                'set ${setIndex + 1}.',
          );
          return;
        }

        final weight = double.tryParse(input.weightController.text.trim());
        if (weight == null || !weight.isFinite || weight < 0) {
          setState(
            () => _error =
                'Enter a valid weight for ${exercise.name}, '
                'set ${setIndex + 1}.',
          );
          return;
        }

        final durationSeconds = exercise.reps == null
            ? int.tryParse(input.durationController.text.trim())
            : null;
        if (exercise.reps == null &&
            (durationSeconds == null || durationSeconds < 1)) {
          setState(
            () => _error =
                'Enter a valid completed duration for ${exercise.name}, '
                'set ${setIndex + 1}.',
          );
          return;
        }

        sets.add({
          if (exercise.isCustom)
            'custom_exercise_id': exercise.id
          else
            'exercise_id': exercise.id,
          'set_number': setIndex + 1,
          'reps_completed': ?reps,
          'weight_kg': weight,
          'duration_seconds': ?durationSeconds,
        });
      }
    }
    if (sets.isEmpty) {
      setState(() => _error = 'Mark at least one set as complete.');
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      final sessionId = widget.session['id'];
      final customPlanDayId = widget.session['custom_plan_day_id'];
      await widget.api.logWorkout(
        token: widget.token,
        workout: {
          if (customPlanDayId is int)
            'custom_plan_day_id': customPlanDayId
          else if (sessionId is int)
            'plan_session_id': sessionId,
          'duration_minutes': duration,
          if (_notesController.text.trim().isNotEmpty)
            'notes': _notesController.text.trim(),
          'sets': sets,
        },
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final focus = widget.session['focus'] as String? ?? 'Workout';

    return Scaffold(
      appBar: AppBar(title: Text(focus)),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Complete your workout',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text('Mark each set you finished, then save your session.'),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (_exercises.isNotEmpty)
              for (var index = 0; index < _exercises.length; index++)
                _buildExerciseCard(index),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('workout-duration-minutes'),
              controller: _durationController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Workout duration',
                suffixText: 'minutes',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const ValueKey('workout-notes'),
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const ValueKey('workout-finish'),
              onPressed: _isSaving || _exercises.isEmpty
                  ? null
                  : _completeWorkout,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(_isSaving ? 'Saving workout...' : 'Finish workout'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExerciseCard(int index) {
    final exercise = _exercises[index];
    return Card(
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              exercise.name,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            for (
              var setIndex = 0;
              setIndex < _setInputs[index].length;
              setIndex++
            ) ...[
              _buildSetFields(index, setIndex),
              if (setIndex + 1 < _setInputs[index].length)
                const Divider(height: 24),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSetFields(int exerciseIndex, int setIndex) {
    final exercise = _exercises[exerciseIndex];
    final input = _setInputs[exerciseIndex][setIndex];
    final setKey = '$exerciseIndex-$setIndex';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CheckboxListTile(
          key: ValueKey('set-complete-$setKey'),
          contentPadding: EdgeInsets.zero,
          value: input.isCompleted,
          title: Text('Set ${setIndex + 1}'),
          subtitle: Text(
            exercise.reps != null
                ? '${exercise.reps} planned reps'
                : '${exercise.durationSeconds ?? 0} seconds planned',
          ),
          onChanged: (value) {
            setState(() => input.isCompleted = value ?? false);
          },
        ),
        if (exercise.reps != null) ...[
          TextField(
            key: ValueKey('set-reps-$setKey'),
            controller: input.repsController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Completed reps',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          key: ValueKey('set-weight-$setKey'),
          controller: input.weightController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
          ],
          decoration: InputDecoration(
            labelText: 'Weight',
            hintText: exercise.isBodyweight ? 'Bodyweight' : null,
            suffixText: 'kg',
            border: OutlineInputBorder(),
          ),
        ),
        if (exercise.reps == null) ...[
          const SizedBox(height: 12),
          TextField(
            key: ValueKey('set-duration-$setKey'),
            controller: input.durationController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'Completed duration',
              hintText: exercise.durationSeconds == null
                  ? null
                  : 'Planned: ${exercise.durationSeconds} sec',
              suffixText: 'seconds',
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ],
    );
  }
}

class _WorkoutSetInput {
  _WorkoutSetInput({int? plannedReps, bool bodyweight = false})
    : repsController = TextEditingController(
        text: plannedReps?.toString() ?? '',
      ),
      weightController = TextEditingController(text: bodyweight ? '0' : '');

  final TextEditingController repsController;
  final TextEditingController weightController;
  final TextEditingController durationController = TextEditingController();
  bool isCompleted = false;

  void dispose() {
    repsController.dispose();
    weightController.dispose();
    durationController.dispose();
  }
}

class _WorkoutExercise {
  const _WorkoutExercise({
    required this.id,
    required this.isCustom,
    required this.name,
    required this.sets,
    required this.reps,
    required this.durationSeconds,
    required this.isBodyweight,
  });

  final int id;
  final bool isCustom;
  final String name;
  final int sets;
  final int? reps;
  final int? durationSeconds;
  final bool isBodyweight;

  factory _WorkoutExercise.fromJson(Map<String, dynamic> json) {
    final exercise = json['exercise'];
    final id = exercise is Map<String, dynamic>
        ? exercise['id']
        : json['exercise_id'];
    final sets = json['sets'];
    if (id is! int || sets is! int || sets < 1) {
      throw const FormatException('This workout contains an invalid exercise.');
    }
    final isCustom = json['source'] == 'custom';
    final reps = json['reps'];
    final durationSeconds = json['duration_seconds'];
    final equipment = exercise is Map<String, dynamic>
        ? exercise['equipment']
        : null;
    final name = exercise is Map<String, dynamic> && exercise['name'] is String
        ? exercise['name'] as String
        : 'Exercise';
    return _WorkoutExercise(
      id: id,
      isCustom: isCustom,
      name: name,
      sets: sets,
      reps: reps is int ? reps : null,
      durationSeconds: durationSeconds is int ? durationSeconds : null,
      isBodyweight:
          equipment is String && equipment.toLowerCase() == 'bodyweight',
    );
  }
}
