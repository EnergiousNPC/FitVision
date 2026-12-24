import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/api_service.dart';
import '../../utils/app_theme.dart';

class FitnessProfileScreen extends StatefulWidget {
  const FitnessProfileScreen({super.key, this.api, this.token});

  final ApiService? api;
  final String? token;

  @override
  State<FitnessProfileScreen> createState() => _FitnessProfileScreenState();
}

class _FitnessProfileScreenState extends State<FitnessProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();

  static const _fitnessGoals = [
    'Muscle Gain',
    'Fat Loss',
    'Improve Endurance',
    'General Fitness',
  ];
  static const _experienceLevels = ['Beginner', 'Intermediate', 'Advanced'];
  static const _fallbackEquipmentOptions = [
    'Dumbbells',
    'Barbell',
    'Resistance Bands',
    'Pull-up Bar',
    'Bench',
    'Kettlebell',
    'Cable Machine',
    'Treadmill',
    'No Equipment',
  ];
  static const _serverEquipmentLabels = <String, String>{
    'Dumbbell': 'Dumbbells',
    'Barbell': 'Barbell',
    'Resistance Band': 'Resistance Bands',
    'Pull-up Bar': 'Pull-up Bar',
    'Bench': 'Bench',
    'Kettlebell': 'Kettlebell',
    'Cable Machine': 'Cable Machine',
    'Treadmill': 'Treadmill',
  };
  static const _sessionDurations = [15, 30, 45, 60, 90];
  static const _heightKey = 'fitness_profile_height';
  static const _weightKey = 'fitness_profile_weight';
  static const _fitnessGoalKey = 'fitness_profile_goal';
  static const _experienceLevelKey = 'fitness_profile_experience';
  static const _equipmentKey = 'fitness_profile_equipment';
  static const _workoutDaysKey = 'fitness_profile_workout_days';
  static const _sessionDurationKey = 'fitness_profile_session_duration';

  String _fitnessGoal = _fitnessGoals.first;
  String _experienceLevel = _experienceLevels.first;
  final Set<String> _selectedEquipment = {};
  List<String> _catalogueEquipment = const ['No Equipment'];
  int _workoutDays = 3;
  int _sessionDuration = 45;
  bool _isLoading = true;
  bool _isLoadingEquipment = false;
  String? _equipmentLoadError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadProfile());
  }

  @override
  void dispose() {
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  String? _validateMeasurement(String? value, String label) {
    final measurement = double.tryParse(value?.trim() ?? '');
    if (measurement == null || measurement <= 0) {
      return 'Enter a valid $label.';
    }
    return null;
  }

  void _toggleEquipment(String equipment, bool selected) {
    setState(() {
      if (equipment == 'No Equipment') {
        if (selected) {
          _selectedEquipment
            ..clear()
            ..add(equipment);
        } else {
          _selectedEquipment.remove(equipment);
        }
      } else {
        _selectedEquipment.remove('No Equipment');
        if (selected) {
          _selectedEquipment.add(equipment);
        } else {
          _selectedEquipment.remove(equipment);
        }
      }
    });
  }

  Future<void> _loadProfile() async {
    final preferences = await SharedPreferences.getInstance();
    final savedGoal = preferences.getString(_fitnessGoalKey);
    final savedExperience = preferences.getString(_experienceLevelKey);
    final savedEquipment = preferences.getStringList(_equipmentKey) ?? [];
    final savedWorkoutDays = preferences.getInt(_workoutDaysKey);
    final savedSessionDuration = preferences.getInt(_sessionDurationKey);
    final equipment = savedEquipment
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toSet();

    if (equipment.contains('No Equipment')) {
      equipment
        ..clear()
        ..add('No Equipment');
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _loadLocalProfile(
        preferences: preferences,
        savedGoal: savedGoal,
        savedExperience: savedExperience,
        equipment: equipment,
        savedWorkoutDays: savedWorkoutDays,
        savedSessionDuration: savedSessionDuration,
      );
    });

    final api = widget.api;
    final token = widget.token;
    if (api != null && token != null && token.trim().isNotEmpty) {
      Map<String, dynamic>? profile;
      ApiException? loadError;
      try {
        profile = await api.getFitnessProfile(token);
      } on ApiException catch (error) {
        loadError = error;
      }

      if (!mounted) {
        return;
      }

      if (profile != null) {
        final serverProfile = profile;
        setState(() => _applyServerProfile(serverProfile));
        await _saveProfilePreferences(preferences);
      }

      await _loadEquipmentCatalogue(api, token);

      if (!mounted) {
        return;
      }

      setState(() => _isLoading = false);
      if (loadError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not load your account profile. Showing saved preferences '
              'on this device. ${loadError.message}',
            ),
          ),
        );
      }
      return;
    }

    setState(() {
      _catalogueEquipment = List<String>.from(_fallbackEquipmentOptions);
      _isLoading = false;
    });
  }

  Future<void> _loadEquipmentCatalogue(ApiService api, String token) async {
    setState(() {
      _isLoadingEquipment = true;
      _equipmentLoadError = null;
    });

    try {
      final items = await api.getEquipment(token);
      if (!mounted) {
        return;
      }
      final labels = <String>[];
      for (final item in items) {
        final rawName = item['name'];
        if (rawName is String && rawName.trim().isNotEmpty) {
          final name = rawName.trim();
          final label = _serverEquipmentLabels[name] ?? name;
          if (!labels.contains(label)) {
            labels.add(label);
          }
        }
      }
      if (!labels.contains('No Equipment')) {
        labels.add('No Equipment');
      }
      setState(() {
        _catalogueEquipment = labels;
        _isLoadingEquipment = false;
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _equipmentLoadError = error.message;
        _catalogueEquipment = const ['No Equipment'];
        _isLoadingEquipment = false;
      });
    }
  }

  void _loadLocalProfile({
    required SharedPreferences preferences,
    required String? savedGoal,
    required String? savedExperience,
    required Set<String> equipment,
    required int? savedWorkoutDays,
    required int? savedSessionDuration,
  }) {
    _heightController.text = preferences.getString(_heightKey) ?? '';
    _weightController.text = preferences.getString(_weightKey) ?? '';
    _fitnessGoal = _fitnessGoals.contains(savedGoal)
        ? savedGoal!
        : _fitnessGoals.first;
    _experienceLevel = _experienceLevels.contains(savedExperience)
        ? savedExperience!
        : _experienceLevels.first;
    _selectedEquipment
      ..clear()
      ..addAll(equipment);
    _workoutDays =
        savedWorkoutDays != null &&
            savedWorkoutDays >= 1 &&
            savedWorkoutDays <= 7
        ? savedWorkoutDays
        : 3;
    _sessionDuration = _sessionDurations.contains(savedSessionDuration)
        ? savedSessionDuration!
        : 45;
  }

  void _applyServerProfile(Map<String, dynamic> profile) {
    final height = profile['height_cm'];
    final weight = profile['weight_kg'];
    if (profile.containsKey('height_cm')) {
      _heightController.text = height is num ? height.toString() : '';
    }
    if (profile.containsKey('weight_kg')) {
      _weightController.text = weight is num ? weight.toString() : '';
    }

    _fitnessGoal = switch (profile['goal']) {
      'build_muscle' => 'Muscle Gain',
      'lose_weight' => 'Fat Loss',
      'improve_endurance' => 'Improve Endurance',
      'maintain' => 'General Fitness',
      _ => _fitnessGoal,
    };
    final experience = profile['experience_level'];
    if (experience is String && experience.isNotEmpty) {
      final label = experience[0].toUpperCase() + experience.substring(1);
      if (_experienceLevels.contains(label)) {
        _experienceLevel = label;
      }
    }

    final rawEquipment = profile['equipment'];
    if (rawEquipment is List) {
      final equipment = <String>{};
      var hasMalformedItem = false;
      for (final item in rawEquipment) {
        if (item is Map) {
          final rawName = item['name'];
          if (rawName is String && rawName.trim().isNotEmpty) {
            final name = rawName.trim();
            equipment.add(_serverEquipmentLabels[name] ?? name);
          } else {
            hasMalformedItem = true;
          }
        } else {
          hasMalformedItem = true;
        }
      }
      // Replace the current selection when the server provided valid items,
      // or explicitly returned an empty list with no malformed entries.
      if (equipment.isNotEmpty || (rawEquipment.isEmpty && !hasMalformedItem)) {
        _selectedEquipment
          ..clear()
          ..addAll(equipment);
      }
    }

    final days = profile['days_per_week'];
    if (days is int && days >= 1 && days <= 7) {
      _workoutDays = days;
    }
    final duration = profile['session_duration_minutes'];
    if (_sessionDurations.contains(duration)) {
      _sessionDuration = duration as int;
    }
  }

  Future<void> _saveProfilePreferences(SharedPreferences preferences) async {
    await Future.wait([
      preferences.setString(_heightKey, _heightController.text),
      preferences.setString(_weightKey, _weightController.text),
      preferences.setString(_fitnessGoalKey, _fitnessGoal),
      preferences.setString(_experienceLevelKey, _experienceLevel),
      preferences.setStringList(_equipmentKey, _selectedEquipment.toList()),
      preferences.setInt(_workoutDaysKey, _workoutDays),
      preferences.setInt(_sessionDurationKey, _sessionDuration),
    ]);
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate() || _isSaving) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);
    final preferences = await SharedPreferences.getInstance();
    await Future.wait([
      preferences.setString(_heightKey, _heightController.text.trim()),
      preferences.setString(_weightKey, _weightController.text.trim()),
      preferences.setString(_fitnessGoalKey, _fitnessGoal),
      preferences.setString(_experienceLevelKey, _experienceLevel),
      preferences.setStringList(_equipmentKey, _selectedEquipment.toList()),
      preferences.setInt(_workoutDaysKey, _workoutDays),
      preferences.setInt(_sessionDurationKey, _sessionDuration),
    ]);

    if (!mounted) {
      return;
    }

    final api = widget.api;
    final token = widget.token;
    final hasSession = api != null && token != null && token.trim().isNotEmpty;
    try {
      if (hasSession) {
        await api.saveFitnessProfile(
          token: token,
          profile: {
            'height_cm': double.parse(_heightController.text.trim()),
            'weight_kg': double.parse(_weightController.text.trim()),
            'goal': switch (_fitnessGoal) {
              'Muscle Gain' => 'build_muscle',
              'Fat Loss' => 'lose_weight',
              'Improve Endurance' => 'improve_endurance',
              _ => 'maintain',
            },
            'experience_level': _experienceLevel.toLowerCase(),
            'days_per_week': _workoutDays,
            'session_duration_minutes': _sessionDuration,
          },
          equipmentLabels: _selectedEquipment.toList(),
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              hasSession
                  ? 'Fitness profile saved and synced to your account.'
                  : 'Fitness profile saved on this device.',
            ),
          ),
        );
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Saved on this device. Backend sync failed: ${error.message}',
            ),
          ),
        );
      }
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
      appBar: AppBar(title: const Text('Fitness profile')),
      body: SafeArea(
        top: false,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildAppearanceSection(context),
                          const SizedBox(height: 24),
                          Text(
                            'Your fitness details',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Set your preferences to shape your workout experience.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.7,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          _buildMeasurements(context),
                          const SizedBox(height: 24),
                          _buildDropdown<String>(
                            context: context,
                            label: 'Fitness goal',
                            value: _fitnessGoal,
                            options: _fitnessGoals,
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _fitnessGoal = value);
                              }
                            },
                          ),
                          const SizedBox(height: 18),
                          _buildDropdown<String>(
                            context: context,
                            label: 'Experience level',
                            value: _experienceLevel,
                            options: _experienceLevels,
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _experienceLevel = value);
                              }
                            },
                          ),
                          const SizedBox(height: 24),
                          _buildSectionTitle(context, 'Available equipment'),
                          const SizedBox(height: 10),
                          if (_isLoadingEquipment)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 8),
                              child: LinearProgressIndicator(),
                            )
                          else if (_equipmentLoadError != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Could not load equipment catalogue: $_equipmentLoadError',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.error,
                                          ),
                                    ),
                                  ),
                                  if (widget.api != null &&
                                      widget.token != null &&
                                      widget.token!.trim().isNotEmpty)
                                    TextButton(
                                      onPressed: () => _loadEquipmentCatalogue(
                                        widget.api!,
                                        widget.token!,
                                      ),
                                      child: const Text('Retry'),
                                    ),
                                ],
                              ),
                            )
                          else if (_catalogueEquipment.length <= 1 &&
                              widget.api != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                'No equipment catalogue items available.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              ..._catalogueEquipment,
                              ..._selectedEquipment.where(
                                (item) => !_catalogueEquipment.contains(item),
                              ),
                            ].map((equipment) {
                              final selected = _selectedEquipment.contains(
                                equipment,
                              );
                              return FilterChip(
                                label: Text(equipment),
                                selected: selected,
                                onSelected: (value) =>
                                    _toggleEquipment(equipment, value),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 24),
                          _buildSectionTitle(context, 'Workout days per week'),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: List.generate(7, (index) {
                              final days = index + 1;
                              return ChoiceChip(
                                label: Text('$days'),
                                selected: _workoutDays == days,
                                onSelected: (_) {
                                  setState(() => _workoutDays = days);
                                },
                              );
                            }),
                          ),
                          const SizedBox(height: 24),
                          _buildSectionTitle(context, 'Session duration'),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _sessionDurations.map((minutes) {
                              return ChoiceChip(
                                label: Text('$minutes min'),
                                selected: _sessionDuration == minutes,
                                onSelected: (_) {
                                  setState(() => _sessionDuration = minutes);
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 32),
                          FilledButton.icon(
                            onPressed: _isSaving ? null : _saveProfile,
                            icon: _isSaving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.save_outlined),
                            label: Text(
                              _isSaving ? 'Saving profile...' : 'Save profile',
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

  Widget _buildMeasurements(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final fields = [
          _buildMeasurementField(
            label: 'Height',
            hint: 'e.g. 175',
            unit: 'cm',
            controller: _heightController,
            validator: (value) => _validateMeasurement(value, 'height'),
          ),
          _buildMeasurementField(
            label: 'Weight',
            hint: 'e.g. 72',
            unit: 'kg',
            controller: _weightController,
            validator: (value) => _validateMeasurement(value, 'weight'),
          ),
        ];

        if (constraints.maxWidth < 440) {
          return Column(
            children: [fields[0], const SizedBox(height: 16), fields[1]],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: fields[0]),
            const SizedBox(width: 16),
            Expanded(child: fields[1]),
          ],
        );
      },
    );
  }

  Widget _buildMeasurementField({
    required String label,
    required String hint,
    required String unit,
    required TextEditingController controller,
    required FormFieldValidator<String> validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
      ],
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixText: unit,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget _buildDropdown<T>({
    required BuildContext context,
    required String label,
    required T value,
    required List<T> options,
    required ValueChanged<T?> onChanged,
  }) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: options
          .map(
            (option) => DropdownMenuItem<T>(
              value: option,
              child: Text(option.toString()),
            ),
          )
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildAppearanceSection(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSectionTitle(context, 'Appearance'),
            const SizedBox(height: 4),
            Text(
              'Choose how FitVision looks on this device.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 12),
            ValueListenableBuilder<ThemeMode>(
              valueListenable: ThemeController.instance,
              builder: (context, themeMode, _) {
                return SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.light,
                      icon: Icon(Icons.light_mode_outlined),
                      label: Text('Light'),
                    ),
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode_outlined),
                      label: Text('Dark'),
                    ),
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.system,
                      icon: Icon(Icons.brightness_auto_outlined),
                      label: Text('System'),
                    ),
                  ],
                  selected: {themeMode},
                  onSelectionChanged: (selection) {
                    if (selection.isNotEmpty) {
                      unawaited(
                        ThemeController.instance.setThemeMode(selection.first),
                      );
                    }
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    );
  }
}
