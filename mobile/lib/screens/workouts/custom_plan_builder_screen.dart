import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/custom_exercise.dart';
import '../../models/custom_workout_plan.dart';
import '../../models/exercise.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/exercise_search.dart';

class CustomPlanBuilderScreen extends StatefulWidget {
  const CustomPlanBuilderScreen({
    super.key,
    this.api,
    this.token,
    this.planId,
  });

  final ApiService? api;
  final String? token;
  final int? planId;

  @override
  State<CustomPlanBuilderScreen> createState() =>
      _CustomPlanBuilderScreenState();
}

class _CustomPlanBuilderScreenState extends State<CustomPlanBuilderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final List<TextEditingController> _focusControllers = [];
  List<CustomPlanDay> _days = [];
  CustomPlanConfig? _config;

  bool _isLoading = true;
  bool _isSaving = false;
  String? _loadError;
  String? _submitError;

  bool get _isEditing => widget.planId != null;

  @override
  void initState() {
    super.initState();
    unawaited(_loadInitialData());
  }

  @override
  void dispose() {
    _titleController.dispose();
    for (final controller in _focusControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final api = widget.api;
    final token = widget.token;
    if (api == null || token == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadError = 'Sign in to create or edit custom workout plans.';
        });
      }
      return;
    }

    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final config = await api.getCustomPlanConfig(token);
      CustomWorkoutPlan? existing;
      if (_isEditing) {
        existing = await api.getCustomPlan(token, widget.planId!);
      }
      if (!mounted) return;

      for (final controller in _focusControllers) {
        controller.dispose();
      }
      _focusControllers.clear();

      if (existing != null) {
        _titleController.text = existing.title;
        _days = existing.days
            .map(
              (d) => d.copyWith(
                exercises: List<CustomPlanExercise>.from(d.exercises),
              ),
            )
            .toList();
        for (final day in _days) {
          _focusControllers.add(TextEditingController(text: day.focus ?? ''));
        }
      } else {
        _days = [const CustomPlanDay(dayNumber: 1, exercises: [])];
        _focusControllers.add(TextEditingController());
      }

      setState(() {
        _config = config;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Failed to load custom plan builder.';
        _isLoading = false;
      });
    }
  }

  void _addDay() {
    final maxDays = _config?.maxDays;
    if (maxDays != null && _days.length >= maxDays) {
      return;
    }
    setState(() {
      _days.add(CustomPlanDay(dayNumber: _days.length + 1, exercises: []));
      _focusControllers.add(TextEditingController());
    });
  }

  void _removeDay(int index) {
    if (_days.length <= 1) {
      return;
    }
    setState(() {
      _days.removeAt(index);
      _focusControllers.removeAt(index).dispose();
      for (var i = 0; i < _days.length; i++) {
        _days[i] = _days[i].copyWith(dayNumber: i + 1);
      }
    });
  }

  Future<void> _openExercisePicker(int dayIndex) async {
    final api = widget.api;
    final token = widget.token;
    final config = _config;
    if (api == null || token == null || config == null) {
      return;
    }

    final selected = await showModalBottomSheet<CustomPlanExercise>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _ExercisePickerSheet(
        api: api,
        token: token,
        config: config,
      ),
    );

    if (selected != null && mounted) {
      setState(() {
        final updatedList = List<CustomPlanExercise>.from(
          _days[dayIndex].exercises,
        )..add(selected);
        _days[dayIndex] = _days[dayIndex].copyWith(exercises: updatedList);
      });
    }
  }

  void _removeExercise(int dayIndex, int exIndex) {
    setState(() {
      final updatedList = List<CustomPlanExercise>.from(
        _days[dayIndex].exercises,
      )..removeAt(exIndex);
      _days[dayIndex] = _days[dayIndex].copyWith(exercises: updatedList);
    });
  }

  void _moveExercise(int dayIndex, int exIndex, int delta) {
    final target = exIndex + delta;
    final list = _days[dayIndex].exercises;
    if (target < 0 || target >= list.length) {
      return;
    }
    setState(() {
      final updatedList = List<CustomPlanExercise>.from(list);
      final item = updatedList.removeAt(exIndex);
      updatedList.insert(target, item);
      _days[dayIndex] = _days[dayIndex].copyWith(exercises: updatedList);
    });
  }

  void _updateExerciseConfig(
    int dayIndex,
    int exIndex, {
    int? sets,
    int? reps,
    int? restSeconds,
  }) {
    setState(() {
      final updatedList = List<CustomPlanExercise>.from(
        _days[dayIndex].exercises,
      );
      updatedList[exIndex] = updatedList[exIndex].copyWith(
        sets: sets,
        reps: reps,
        restSeconds: restSeconds,
      );
      _days[dayIndex] = _days[dayIndex].copyWith(exercises: updatedList);
    });
  }

  Future<void> _savePlan() async {
    if (_isSaving || !_formKey.currentState!.validate()) {
      return;
    }

    for (var i = 0; i < _days.length; i++) {
      if (_days[i].exercises.isEmpty) {
        setState(() {
          _submitError = 'Day ${i + 1} must contain at least one exercise.';
        });
        return;
      }
    }

    final api = widget.api;
    final token = widget.token;
    if (api == null || token == null) {
      return;
    }

    final daysPayload = <Map<String, Object?>>[];
    for (var i = 0; i < _days.length; i++) {
      final focus = _focusControllers[i].text.trim();
      daysPayload.add(
        _days[i].copyWith(focus: focus.isEmpty ? null : focus).toPayload(),
      );
    }

    final payload = <String, Object?>{
      'title': _titleController.text.trim(),
      'days': daysPayload,
    };

    setState(() {
      _isSaving = true;
      _submitError = null;
    });

    try {
      if (_isEditing) {
        await api.updateCustomPlan(token, widget.planId!, payload);
      } else {
        await api.createCustomPlan(token, payload);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _submitError = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitError = 'Failed to save custom workout plan.');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit custom plan' : 'Create your own plan'),
      ),
      body: SafeArea(child: _buildBody(context)),
    );
  }

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark
        ? AppColors.limeAccent
        : AppColors.limeAccentDark;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_outlined,
                size: 48,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 12),
              Text(_loadError!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loadInitialData,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    final maxDays = _config?.maxDays ?? 7;
    final canAddDay = _days.length < maxDays;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Plan title *',
                    hintText: 'e.g. My Push Pull Split',
                  ),
                  validator: (value) {
                    final trimmed = value?.trim() ?? '';
                    if (trimmed.isEmpty) {
                      return 'Plan title is required.';
                    }
                    if (trimmed.length > 150) {
                      return 'Plan title must be at most 150 characters.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Days (${_days.length}/$maxDays)',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: canAddDay ? _addDay : null,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add Day'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < _days.length; i++) ...[
                  _buildDayCard(context, i, accentColor, isDark),
                  if (i < _days.length - 1) const SizedBox(height: 16),
                ],
                if (_submitError != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _submitError!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _isSaving ? null : _savePlan,
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_isEditing ? 'Save changes' : 'Save custom plan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDayCard(
    BuildContext context,
    int dayIndex,
    Color accentColor,
    bool isDark,
  ) {
    final theme = Theme.of(context);
    final day = _days[dayIndex];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: isDark ? 0.16 : 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'DAY ${day.dayNumber}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (_days.length > 1)
                  IconButton(
                    tooltip: 'Remove Day ${day.dayNumber}',
                    onPressed: () => _removeDay(dayIndex),
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _focusControllers[dayIndex],
              decoration: const InputDecoration(
                labelText: 'Day focus (optional)',
                hintText: 'e.g. Push, Upper Body, Legs',
              ),
              validator: (value) {
                if ((value?.trim().length ?? 0) > 100) {
                  return 'Focus must be at most 100 characters.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            if (day.exercises.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'No exercises added yet.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                  ),
                ),
              )
            else
              for (var exIdx = 0; exIdx < day.exercises.length; exIdx++) ...[
                _buildExerciseRow(
                  context,
                  dayIndex,
                  exIdx,
                  day.exercises[exIdx],
                  day.exercises.length,
                ),
                if (exIdx < day.exercises.length - 1) const Divider(height: 20),
              ],
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => _openExercisePicker(dayIndex),
              icon: const Icon(Icons.add_circle_outline_rounded),
              label: const Text('Add exercise'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExerciseRow(
    BuildContext context,
    int dayIndex,
    int exIndex,
    CustomPlanExercise item,
    int totalCount,
  ) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${exIndex + 1}. ${item.name}',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (exIndex > 0)
              IconButton(
                tooltip: 'Move up',
                onPressed: () => _moveExercise(dayIndex, exIndex, -1),
                icon: const Icon(Icons.arrow_upward_rounded, size: 18),
              ),
            if (exIndex < totalCount - 1)
              IconButton(
                tooltip: 'Move down',
                onPressed: () => _moveExercise(dayIndex, exIndex, 1),
                icon: const Icon(Icons.arrow_downward_rounded, size: 18),
              ),
            IconButton(
              tooltip: 'Remove exercise',
              onPressed: () => _removeExercise(dayIndex, exIndex),
              icon: const Icon(Icons.close_rounded, size: 18),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            _NumberStepper(
              label: 'Sets',
              value: item.sets,
              min: 1,
              onChanged: (v) =>
                  _updateExerciseConfig(dayIndex, exIndex, sets: v),
            ),
            _NumberStepper(
              label: 'Reps',
              value: item.reps,
              min: 1,
              onChanged: (v) =>
                  _updateExerciseConfig(dayIndex, exIndex, reps: v),
            ),
            _NumberStepper(
              label: 'Rest (s)',
              value: item.restSeconds,
              min: 0,
              step: 15,
              onChanged: (v) =>
                  _updateExerciseConfig(dayIndex, exIndex, restSeconds: v),
            ),
          ],
        ),
      ],
    );
  }
}

class _NumberStepper extends StatelessWidget {
  const _NumberStepper({
    required this.label,
    required this.value,
    required this.min,
    required this.onChanged,
    this.step = 1,
  });

  final String label;
  final int value;
  final int min;
  final int step;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outline),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          InkWell(
            onTap: value - step >= min ? () => onChanged(value - step) : null,
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.remove_rounded, size: 16),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              '$value',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          InkWell(
            onTap: () => onChanged(value + step),
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.add_rounded, size: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExercisePickerSheet extends StatefulWidget {
  const _ExercisePickerSheet({
    required this.api,
    required this.token,
    required this.config,
  });

  final ApiService api;
  final String token;
  final CustomPlanConfig config;

  @override
  State<_ExercisePickerSheet> createState() => _ExercisePickerSheetState();
}

class _ExercisePickerSheetState extends State<_ExercisePickerSheet> {
  final _searchController = TextEditingController();
  List<Exercise> _publicExercises = const [];
  List<CustomExercise> _customExercises = const [];
  bool _isPublicLoading = true;
  bool _isCustomLoading = true;
  String? _publicError;
  String? _customError;
  String? _selectionError;
  String _query = '';

  @override
  void initState() {
    super.initState();
    unawaited(_loadPublicExercises());
    unawaited(_loadCustomExercises());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPublicExercises() async {
    setState(() {
      _isPublicLoading = true;
      _publicError = null;
    });
    try {
      final exercises = await widget.api.getExercises(widget.token);
      if (!mounted) return;
      setState(() {
        _publicExercises = exercises;
        _isPublicLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _publicError = error.message;
        _isPublicLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _publicError = 'Failed to load public exercises.';
        _isPublicLoading = false;
      });
    }
  }

  Future<void> _loadCustomExercises() async {
    setState(() {
      _isCustomLoading = true;
      _customError = null;
    });
    try {
      final exercises = await widget.api.getMyExercises(widget.token);
      if (!mounted) return;
      setState(() {
        _customExercises = exercises;
        _isCustomLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _customError = error.message;
        _isCustomLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _customError = 'Failed to load custom exercises.';
        _isCustomLoading = false;
      });
    }
  }

  Widget _buildErrorBanner(
    BuildContext context,
    String message,
    VoidCallback onRetry,
  ) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredCustom = searchByName<CustomExercise>(
      _customExercises,
      _query,
      (e) => e.name,
    );
    final filteredPublic = searchExercises(_publicExercises, _query);
    final isInitialLoading =
        _isPublicLoading &&
        _isCustomLoading &&
        _publicExercises.isEmpty &&
        _customExercises.isEmpty;

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Select exercise',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'Search public & my exercises...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close_rounded),
                        )
                      : null,
                ),
              ),
            ),
            if (_selectionError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(
                  _selectionError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            Expanded(
              child: isInitialLoading
                  ? const Center(child: CircularProgressIndicator())
                  : (filteredCustom.isEmpty &&
                        filteredPublic.isEmpty &&
                        _publicError == null &&
                        _customError == null)
                  ? const Center(child: Text('No matching exercises found.'))
                  : ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                      children: [
                        if (_customError != null)
                          _buildErrorBanner(
                            context,
                            _customError!,
                            _loadCustomExercises,
                          ),
                        if (filteredCustom.isNotEmpty) ...[
                          const Padding(
                            padding: EdgeInsets.fromLTRB(8, 8, 8, 4),
                            child: Text(
                              'My Exercises',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          for (final item in filteredCustom)
                            ListTile(
                              title: Text(item.name),
                              subtitle: Text(item.muscleGroup),
                              trailing: const Icon(Icons.add_rounded),
                              onTap: () {
                                Navigator.of(context).pop(
                                  CustomPlanExercise(
                                    source: 'custom',
                                    exerciseId: item.id,
                                    name: item.name,
                                    muscleGroup: item.muscleGroup,
                                    equipment: item.equipment,
                                    sets: widget.config.defaultSets,
                                    reps: widget.config.defaultReps,
                                    restSeconds:
                                        widget.config.defaultRestSeconds,
                                  ),
                                );
                              },
                            ),
                        ],
                        if (_publicError != null)
                          _buildErrorBanner(
                            context,
                            _publicError!,
                            _loadPublicExercises,
                          ),
                        if (filteredPublic.isNotEmpty) ...[
                          const Padding(
                            padding: EdgeInsets.fromLTRB(8, 12, 8, 4),
                            child: Text(
                              'Exercise Library',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          for (final item in filteredPublic)
                            ListTile(
                              title: Text(item.name),
                              subtitle: Text(
                                '${item.muscleGroup} • ${item.equipment}',
                              ),
                              trailing: const Icon(Icons.add_rounded),
                              onTap: () {
                                final id = item.id;
                                if (id is! int || id <= 0) {
                                  setState(() {
                                    _selectionError =
                                        'Selected exercise has an invalid ID.';
                                  });
                                  return;
                                }
                                Navigator.of(context).pop(
                                  CustomPlanExercise(
                                    source: 'public',
                                    exerciseId: id,
                                    name: item.name,
                                    muscleGroup: item.muscleGroup,
                                    equipment: item.equipment,
                                    sets: widget.config.defaultSets,
                                    reps: widget.config.defaultReps,
                                    restSeconds:
                                        widget.config.defaultRestSeconds,
                                  ),
                                );
                              },
                            ),
                        ],
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }
}
