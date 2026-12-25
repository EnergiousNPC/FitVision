import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/custom_exercise.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';

class MyExercisesScreen extends StatefulWidget {
  const MyExercisesScreen({super.key, this.api, this.token});

  final ApiService? api;
  final String? token;

  @override
  State<MyExercisesScreen> createState() => _MyExercisesScreenState();
}

class _MyExercisesScreenState extends State<MyExercisesScreen> {
  List<CustomExercise> _exercises = const [];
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
          _error = 'Sign in to manage your custom exercises.';
        });
      }
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final exercises = await api.getMyExercises(token);
      if (!mounted) return;
      setState(() {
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
        _error = 'Failed to load custom exercises.';
        _isLoading = false;
      });
    }
  }

  Future<void> _openCreateForm() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) =>
            MyExerciseFormScreen(api: widget.api, token: widget.token),
      ),
    );
    if (created == true && mounted) {
      await _load();
    }
  }

  Future<void> _openDetail(CustomExercise exercise) async {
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
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authenticated = widget.api != null && widget.token != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Exercises'),
        actions: [
          if (authenticated)
            IconButton(
              tooltip: 'Refresh',
              onPressed: _isLoading ? null : _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      floatingActionButton: authenticated
          ? FloatingActionButton.extended(
              onPressed: _openCreateForm,
              backgroundColor: AppColors.limeAccent,
              foregroundColor: AppColors.charcoalInk,
              icon: const Icon(Icons.add_rounded),
              label: const Text('New exercise'),
            )
          : null,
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

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.cloud_off_outlined,
                  size: 48,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: 12),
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
        ),
      );
    }

    if (_exercises.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 64),
            Icon(Icons.fitness_center_outlined, size: 52, color: accentColor),
            const SizedBox(height: 16),
            Text(
              'No custom exercises yet',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Create your own private exercises to keep track of movements '
              'tailored to your routine.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: FilledButton.icon(
                onPressed: _openCreateForm,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Create exercise'),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
        itemCount: _exercises.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final exercise = _exercises[index];
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: _CustomExerciseCard(
                exercise: exercise,
                accentColor: accentColor,
                isDark: isDark,
                onTap: () => _openDetail(exercise),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CustomExerciseCard extends StatelessWidget {
  const _CustomExerciseCard({
    required this.exercise,
    required this.accentColor,
    required this.isDark,
    required this.onTap,
  });

  final CustomExercise exercise;
  final Color accentColor;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final equipmentText = exercise.equipment?.trim().isNotEmpty == true
        ? exercise.equipment!.trim()
        : 'Bodyweight';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _TagChip(
                          label: _titleCase(exercise.muscleGroup),
                          color: accentColor,
                          isDark: isDark,
                        ),
                        _TagChip(label: equipmentText, isDark: isDark),
                      ],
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

class MyExerciseDetailScreen extends StatefulWidget {
  const MyExerciseDetailScreen({
    super.key,
    required this.exercise,
    this.api,
    this.token,
  });

  final CustomExercise exercise;
  final ApiService? api;
  final String? token;

  @override
  State<MyExerciseDetailScreen> createState() => _MyExerciseDetailScreenState();
}

class _MyExerciseDetailScreenState extends State<MyExerciseDetailScreen> {
  late CustomExercise _exercise = widget.exercise;
  bool _isDeleting = false;
  bool _wasModified = false;

  Future<void> _openEdit() async {
    final updated = await Navigator.of(context).push<CustomExercise>(
      MaterialPageRoute<CustomExercise>(
        builder: (context) => MyExerciseFormScreen(
          api: widget.api,
          token: widget.token,
          existingExercise: _exercise,
        ),
      ),
    );
    if (updated != null && mounted) {
      setState(() {
        _exercise = updated;
        _wasModified = true;
      });
    }
  }

  Future<void> _confirmAndDelete() async {
    final api = widget.api;
    final token = widget.token;
    if (api == null || token == null || _isDeleting) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete exercise?'),
        content: Text(
          'Are you sure you want to delete "${_exercise.name}"? '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() => _isDeleting = true);
    try {
      await api.deleteMyExercise(token, _exercise.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to delete custom exercise.')),
      );
    } finally {
      if (mounted) {
        setState(() => _isDeleting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark
        ? AppColors.limeAccent
        : AppColors.limeAccentDark;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_wasModified);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Exercise details'),
          actions: [
            IconButton(
              tooltip: 'Edit',
              onPressed: _isDeleting ? null : _openEdit,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Delete',
              onPressed: _isDeleting ? null : _confirmAndDelete,
              icon: _isDeleting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _exercise.name,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                _TagChip(
                                  label: _titleCase(_exercise.muscleGroup),
                                  color: accentColor,
                                  isDark: isDark,
                                ),
                                _TagChip(
                                  label:
                                      _exercise.equipment?.trim().isNotEmpty ==
                                          true
                                      ? _exercise.equipment!.trim()
                                      : 'Bodyweight',
                                  isDark: isDark,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_exercise.description?.trim().isNotEmpty == true) ...[
                      const SizedBox(height: 16),
                      _DetailSection(
                        title: 'Description',
                        body: _exercise.description!.trim(),
                      ),
                    ],
                    if (_exercise.instructions?.trim().isNotEmpty == true) ...[
                      const SizedBox(height: 16),
                      _DetailSection(
                        title: 'Instructions',
                        body: _exercise.instructions!.trim(),
                      ),
                    ],
                    if (_exercise.videoUrl?.trim().isNotEmpty == true) ...[
                      const SizedBox(height: 16),
                      _DetailSection(
                        title: 'Video URL',
                        body: _exercise.videoUrl!.trim(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(body, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}

class MyExerciseFormScreen extends StatefulWidget {
  const MyExerciseFormScreen({
    super.key,
    this.api,
    this.token,
    this.existingExercise,
  });

  final ApiService? api;
  final String? token;
  final CustomExercise? existingExercise;

  @override
  State<MyExerciseFormScreen> createState() => _MyExerciseFormScreenState();
}

class _MyExerciseFormScreenState extends State<MyExerciseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _muscleGroupController;
  late final TextEditingController _equipmentController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _instructionsController;
  late final TextEditingController _videoUrlController;

  bool _isSaving = false;
  String? _submitError;

  bool get _isEditing => widget.existingExercise != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingExercise;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _muscleGroupController = TextEditingController(
      text: existing?.muscleGroup ?? '',
    );
    _equipmentController = TextEditingController(
      text: existing?.equipment ?? '',
    );
    _descriptionController = TextEditingController(
      text: existing?.description ?? '',
    );
    _instructionsController = TextEditingController(
      text: existing?.instructions ?? '',
    );
    _videoUrlController = TextEditingController(
      text: existing?.videoUrl ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _muscleGroupController.dispose();
    _equipmentController.dispose();
    _descriptionController.dispose();
    _instructionsController.dispose();
    _videoUrlController.dispose();
    super.dispose();
  }

  String? _validateRequired(String? value, String label, int maxLength) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return '$label is required.';
    }
    if (trimmed.length > maxLength) {
      return '$label must be at most $maxLength characters.';
    }
    return null;
  }

  String? _validateVideoUrl(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return null;
    }
    if (trimmed.length > 255) {
      return 'Video URL must be at most 255 characters.';
    }
    final uri = Uri.tryParse(trimmed);
    final scheme = uri?.scheme.toLowerCase();
    if (uri == null ||
        (scheme != 'http' && scheme != 'https') ||
        uri.host.isEmpty) {
      return 'Enter a valid HTTP or HTTPS URL.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) {
      return;
    }

    final api = widget.api;
    final token = widget.token;
    if (api == null || token == null) {
      setState(() {
        _submitError = 'Sign in to save custom exercises.';
      });
      return;
    }

    final equipment = _equipmentController.text.trim();
    final description = _descriptionController.text.trim();
    final instructions = _instructionsController.text.trim();
    final videoUrl = _videoUrlController.text.trim();

    final payload = <String, Object?>{
      'name': _nameController.text.trim(),
      'muscle_group': _muscleGroupController.text.trim(),
      'equipment': equipment.isEmpty ? null : equipment,
      'description': description.isEmpty ? null : description,
      'instructions': instructions.isEmpty ? null : instructions,
      'video_url': videoUrl.isEmpty ? null : videoUrl,
    };

    setState(() {
      _isSaving = true;
      _submitError = null;
    });

    try {
      if (_isEditing) {
        final updated = await api.updateMyExercise(
          token,
          widget.existingExercise!.id,
          payload,
        );
        if (!mounted) return;
        Navigator.of(context).pop(updated);
      } else {
        await api.createMyExercise(token, payload);
        if (!mounted) return;
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _submitError = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitError = 'Failed to save custom exercise.');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit exercise' : 'New custom exercise'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _nameController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Exercise name *',
                        hintText: 'e.g. Cable Lateral Raise',
                      ),
                      validator: (value) =>
                          _validateRequired(value, 'Exercise name', 150),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _muscleGroupController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Target muscle group *',
                        hintText: 'e.g. Shoulders',
                      ),
                      validator: (value) =>
                          _validateRequired(value, 'Target muscle group', 50),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _equipmentController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Equipment (optional)',
                        hintText: 'e.g. Cable Machine or Bodyweight',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 2,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Description (optional)',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _instructionsController,
                      maxLines: 3,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Instructions (optional)',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _videoUrlController,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'Video URL (optional)',
                        hintText: 'https://www.youtube.com/watch?v=...',
                      ),
                      validator: _validateVideoUrl,
                    ),
                    if (_submitError != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _submitError!,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _isSaving ? null : _submit,
                      child: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              _isEditing ? 'Save changes' : 'Create exercise',
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.label, required this.isDark, this.color});

  final String label;
  final bool isDark;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bgColor = color != null
        ? color!.withValues(alpha: isDark ? 0.16 : 0.14)
        : theme.colorScheme.onSurface.withValues(alpha: isDark ? 0.1 : 0.06);
    final textColor =
        color ?? theme.colorScheme.onSurface.withValues(alpha: 0.78);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: textColor,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

String _titleCase(String value) {
  if (value.isEmpty) return value;
  return value
      .split(RegExp(r'[_\s]+'))
      .map(
        (part) => part.isEmpty
            ? part
            : '${part[0].toUpperCase()}${part.substring(1)}',
      )
      .join(' ');
}
