import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/custom_exercise.dart';
import '../../models/exercise.dart';
import '../../services/api_service.dart';
import '../../utils/exercise_search.dart';
import 'exercise_detail_screen.dart';
import 'my_exercises_screen.dart';

class ExerciseLibraryScreen extends StatefulWidget {
  const ExerciseLibraryScreen({super.key, this.api, this.token});

  final ApiService? api;
  final String? token;

  @override
  State<ExerciseLibraryScreen> createState() => _ExerciseLibraryScreenState();
}

class _ExerciseLibraryScreenState extends State<ExerciseLibraryScreen> {
  final _searchController = TextEditingController();
  List<Exercise> _exercises = [];
  List<CustomExercise> _customExercises = [];
  List<Map<String, dynamic>> _equipment = [];
  bool _isLoading = true;
  String? _error;
  String? _customError;
  String? _muscle;
  String? _difficulty;
  int? _equipmentId;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await Future.wait([
      _loadPublicExercises(),
      _loadCustomExercises(),
    ]);
  }

  Future<void> _loadPublicExercises() async {
    final api = widget.api;
    final token = widget.token;
    if (api == null || token == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Sign in to access the exercise library.';
        });
      }
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final equipment = await api.getEquipment(token);
      final exercises = await api.getExercises(
        token,
        muscle: _muscle,
        difficulty: _difficulty,
        equipmentId: _equipmentId,
      );
      if (!mounted) return;
      setState(() {
        _equipment = equipment;
        _exercises = exercises;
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
        _error = 'Failed to load exercises.';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadCustomExercises() async {
    final api = widget.api;
    final token = widget.token;
    if (api == null || token == null) {
      return;
    }

    if (mounted) {
      setState(() => _customError = null);
    }
    try {
      final custom = await api.getMyExercises(token);
      if (!mounted) return;
      setState(() {
        _customExercises = custom;
        _customError = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _customError = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _customError = 'Could not load your custom exercises.');
    }
  }

  Future<void> _openCustomExercise(CustomExercise exercise) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) => MyExerciseDetailScreen(
          exercise: exercise,
          api: widget.api,
          token: widget.token,
        ),
      ),
    );
    if (changed == true && mounted) {
      await _loadCustomExercises();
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

  void _openExercise(Exercise exercise) {
    final exerciseId = exercise.id is int ? exercise.id as int : 0;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ExerciseDetailScreen(
          api: widget.api,
          token: widget.token,
          exerciseId: exerciseId,
          initialExercise: exercise,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final muscleGroups = _exercises
        .map((exercise) => exercise.muscleGroup)
        .toSet()
        .toList()
      ..sort();

    return SafeArea(
      top: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Exercise Library',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (context) => MyExercisesScreen(
                          api: widget.api,
                          token: widget.token,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.folder_special_outlined, size: 18),
                  label: const Text('My Exercises'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() => _searchQuery = value);
              },
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search exercises...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
            ),
          ),
          _buildFilters(muscleGroups),
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  Widget _buildFilters(List<String> muscleGroups) {
    final equipmentOptions = <DropdownMenuItem<int?>>[
      const DropdownMenuItem<int?>(value: null, child: Text('All equipment')),
      const DropdownMenuItem<int?>(value: 0, child: Text('Bodyweight')),
      ..._equipment.where((item) => item['id'] is int).map((item) {
        final id = item['id'] as int;
        final name = item['name'] is String ? item['name'] as String : 'Equipment';
        return DropdownMenuItem<int?>(value: id, child: Text(name));
      }),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _FilterDropdown<String>(
            label: 'Muscle',
            value: _muscle,
            items: [
              const DropdownMenuItem<String>(value: null, child: Text('All muscles')),
              ...muscleGroups.map(
                (muscle) => DropdownMenuItem<String>(
                  value: muscle,
                  child: Text(_titleCase(muscle)),
                ),
              ),
            ],
            onChanged: (value) {
              setState(() => _muscle = value);
              unawaited(_load());
            },
          ),
          _FilterDropdown<String>(
            label: 'Difficulty',
            value: _difficulty,
            items: const [
              DropdownMenuItem<String>(value: null, child: Text('All levels')),
              DropdownMenuItem<String>(value: 'beginner', child: Text('Beginner')),
              DropdownMenuItem<String>(value: 'intermediate', child: Text('Intermediate')),
              DropdownMenuItem<String>(value: 'advanced', child: Text('Advanced')),
            ],
            onChanged: (value) {
              setState(() => _difficulty = value);
              unawaited(_load());
            },
          ),
          _FilterDropdown<int>(
            label: 'Equipment',
            value: _equipmentId,
            items: equipmentOptions,
            onChanged: (value) {
              setState(() => _equipmentId = value);
              unawaited(_load());
            },
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final hasSearch = _searchQuery.trim().isNotEmpty;
    final filteredExercises = searchExercises(_exercises, _searchQuery);
    final filteredCustom = hasSearch
        ? searchByName<CustomExercise>(
            _customExercises,
            _searchQuery,
            (e) => e.name,
          )
        : const <CustomExercise>[];

    if (_error != null && (!hasSearch || filteredCustom.isEmpty)) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 48),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loadPublicExercises,
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    if (filteredExercises.isEmpty && filteredCustom.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_customError != null) ...[
                _buildCustomErrorBanner(context),
                const SizedBox(height: 16),
              ],
              const Icon(Icons.search_off_outlined, size: 48),
              const SizedBox(height: 12),
              Text(
                hasSearch
                    ? 'No exercises match "${_searchQuery.trim()}".'
                    : 'No exercises match these filters.',
                textAlign: TextAlign.center,
              ),
              if (hasSearch) ...[
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                  child: const Text('Clear search'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    if (!hasSearch) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            if (_customError != null) ...[
              _buildCustomErrorBanner(context),
              const SizedBox(height: 10),
            ],
            for (var i = 0; i < filteredExercises.length; i++) ...[
              _buildPublicExerciseCard(filteredExercises[i]),
              if (i < filteredExercises.length - 1) const SizedBox(height: 10),
            ],
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          if (_error != null) ...[
            _buildPublicErrorBanner(context),
            const SizedBox(height: 10),
          ],
          if (_customError != null) ...[
            _buildCustomErrorBanner(context),
            const SizedBox(height: 10),
          ],
          if (filteredExercises.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Public Exercises',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (var i = 0; i < filteredExercises.length; i++) ...[
              _buildPublicExerciseCard(filteredExercises[i]),
              if (i < filteredExercises.length - 1) const SizedBox(height: 10),
            ],
          ],
          if (filteredCustom.isNotEmpty) ...[
            if (filteredExercises.isNotEmpty) const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'My Exercises',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (var i = 0; i < filteredCustom.length; i++) ...[
              _buildCustomExerciseCard(filteredCustom[i]),
              if (i < filteredCustom.length - 1) const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildPublicErrorBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer.withValues(
          alpha: 0.45,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_outlined, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _error!,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          TextButton(
            onPressed: _loadPublicExercises,
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomErrorBanner(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                _customError!,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            TextButton(
              onPressed: _loadCustomExercises,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomExerciseCard(CustomExercise exercise) {
    final equipmentText = exercise.equipment?.trim().isNotEmpty == true
        ? exercise.equipment!.trim()
        : 'Bodyweight';
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openCustomExercise(exercise),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _ExerciseTag(
                          label: _titleCase(exercise.muscleGroup),
                        ),
                        _ExerciseTag(label: equipmentText),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPublicExerciseCard(Exercise exercise) {
    return Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _openExercise(exercise),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            exercise.name,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _InfoChip(_titleCase(exercise.muscleGroup)),
                              _InfoChip(_titleCase(exercise.difficulty)),
                              _InfoChip(exercise.equipment),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ),
          );
  }
}

class _ExerciseTag extends StatelessWidget {
  const _ExerciseTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _FilterDropdown<T> extends StatelessWidget {
  const _FilterDropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final List<DropdownMenuItem<T?>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 4),
        DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.35),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<T?>(
                value: value,
                isDense: true,
                items: items,
                onChanged: onChanged,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium,
      ),
    );
  }
}
