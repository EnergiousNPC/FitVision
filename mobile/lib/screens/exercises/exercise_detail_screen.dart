import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/exercise.dart';
import '../../services/api_service.dart';

class ExerciseDetailScreen extends StatefulWidget {
  const ExerciseDetailScreen({
    super.key,
    required this.exerciseId,
    this.api,
    this.token,
    this.initialExercise,
  });

  final int exerciseId;
  final ApiService? api;
  final String? token;
  final Exercise? initialExercise;

  @override
  State<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends State<ExerciseDetailScreen> {
  late Exercise _exercise;
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _exercise = widget.initialExercise ??
        Exercise(
          id: widget.exerciseId,
          name: 'Exercise',
          muscleGroup: 'General',
          difficulty: 'Beginner',
          equipment: 'Bodyweight',
          equipmentId: null,
          description: null,
          instructions: null,
        );
    if (widget.api != null && widget.token != null) {
      unawaited(_loadDetail());
    }
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final exercise =
          await widget.api!.getExercise(widget.token!, widget.exerciseId);
      if (!mounted) return;
      setState(() {
        _exercise = exercise;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _isLoading = false;
      });
    }
  }

  String _titleCase(String value) {
    if (value.isEmpty) return value;
    return value
        .split(RegExp(r'[_\s]+'))
        .map((part) =>
            part.isEmpty ? part : '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');
  }

  List<String> _instructionSteps() {
    final instructions = _exercise.instructions;
    if (instructions is List<String>) {
      return instructions.where((step) => step.trim().isNotEmpty).toList();
    }
    if (instructions is String) {
      final value = instructions.trim();
      if (value.isEmpty) return [];
      return value
          .split(',')
          .map((step) => step.trim())
          .where((step) => step.isNotEmpty)
          .toList();
    }
    return [];
  }

  @override
  Widget build(BuildContext context) {
    final steps = _instructionSteps();
    return Scaffold(
      appBar: AppBar(title: const Text('Exercise details')),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_isLoading) const LinearProgressIndicator(),
                  Text(
                    _exercise.name,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(
                        label: Text(
                          'Muscle: ${_titleCase(_exercise.muscleGroup)}',
                        ),
                      ),
                      Chip(
                        label: Text(
                          'Difficulty: ${_titleCase(_exercise.difficulty)}',
                        ),
                      ),
                      Chip(label: Text('Equipment: ${_exercise.equipment}')),
                    ],
                  ),
                  if (_exercise.description?.isNotEmpty == true) ...[
                    const SizedBox(height: 18),
                    Text(
                      _exercise.description!,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _error!,
                      style: TextThemeError.text(context),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    'Instructions',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 10),
                  if (steps.isEmpty)
                    const Text('No instructions are available for this exercise.')
                  else
                    ...steps.asMap().entries.map(
                          (entry) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    radius: 14,
                                    child: Text('${entry.key + 1}',
                                        style: const TextStyle(fontSize: 12)),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(child: Text(entry.value)),
                                ],
                              ),
                            ),
                          ),
                        ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TextThemeError {
  static TextStyle? text(BuildContext context) {
    return Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Theme.of(context).colorScheme.error,
        );
  }
}
