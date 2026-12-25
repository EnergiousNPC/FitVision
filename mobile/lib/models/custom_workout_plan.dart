class CustomPlanConfig {
  const CustomPlanConfig({
    required this.maxDays,
    required this.defaultSets,
    required this.defaultReps,
    required this.defaultRestSeconds,
  });

  final int maxDays;
  final int defaultSets;
  final int defaultReps;
  final int defaultRestSeconds;

  factory CustomPlanConfig.fromJson(Map<String, dynamic> json) {
    final maxDays = json['max_days'];
    final defaultSets = json['default_sets'];
    final defaultReps = json['default_reps'];
    final defaultRestSeconds = json['default_rest_seconds'];
    if (maxDays is! int ||
        defaultSets is! int ||
        defaultReps is! int ||
        defaultRestSeconds is! int) {
      throw const FormatException('CustomPlanConfig response is invalid.');
    }
    return CustomPlanConfig(
      maxDays: maxDays,
      defaultSets: defaultSets,
      defaultReps: defaultReps,
      defaultRestSeconds: defaultRestSeconds,
    );
  }
}

class CustomWorkoutPlanSummary {
  const CustomWorkoutPlanSummary({
    required this.id,
    required this.title,
    required this.dayCount,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String title;
  final int dayCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory CustomWorkoutPlanSummary.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! int) {
      throw const FormatException('CustomWorkoutPlanSummary has an invalid id.');
    }
    return CustomWorkoutPlanSummary(
      id: id,
      title: json['title'] is String ? json['title'] as String : 'Custom Plan',
      dayCount: json['day_count'] is int ? json['day_count'] as int : 0,
      createdAt: json['created_at'] is String
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] is String
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }
}

class CustomPlanExercise {
  const CustomPlanExercise({
    required this.source,
    required this.exerciseId,
    required this.name,
    required this.muscleGroup,
    required this.sets,
    required this.reps,
    required this.restSeconds,
    this.id,
    this.exerciseOrder,
    this.equipment,
  });

  final int? id;
  final String source;
  final int exerciseId;
  final int? exerciseOrder;
  final String name;
  final String muscleGroup;
  final String? equipment;
  final int sets;
  final int reps;
  final int restSeconds;

  CustomPlanExercise copyWith({
    int? sets,
    int? reps,
    int? restSeconds,
    int? exerciseOrder,
  }) {
    return CustomPlanExercise(
      id: id,
      source: source,
      exerciseId: exerciseId,
      exerciseOrder: exerciseOrder ?? this.exerciseOrder,
      name: name,
      muscleGroup: muscleGroup,
      equipment: equipment,
      sets: sets ?? this.sets,
      reps: reps ?? this.reps,
      restSeconds: restSeconds ?? this.restSeconds,
    );
  }

  Map<String, Object?> toPayload() {
    return {
      'source': source,
      'exercise_id': exerciseId,
      'sets': sets,
      'reps': reps,
      'rest_seconds': restSeconds,
    };
  }

  factory CustomPlanExercise.fromJson(Map<String, dynamic> json) {
    final source = json['source'];
    final exerciseId = json['exercise_id'];
    final sets = json['sets'];
    final reps = json['reps'];
    final restSeconds = json['rest_seconds'];
    if (source is! String ||
        exerciseId is! int ||
        sets is! int ||
        reps is! int ||
        restSeconds is! int) {
      throw const FormatException('CustomPlanExercise response is invalid.');
    }
    final nested = json['exercise'];
    final nestedMap = nested is Map<String, dynamic>
        ? nested
        : const <String, dynamic>{};

    return CustomPlanExercise(
      id: json['id'] is int ? json['id'] as int : null,
      source: source,
      exerciseId: exerciseId,
      exerciseOrder: json['exercise_order'] is int
          ? json['exercise_order'] as int
          : null,
      name: nestedMap['name'] is String
          ? nestedMap['name'] as String
          : 'Exercise',
      muscleGroup: nestedMap['muscle_group'] is String
          ? nestedMap['muscle_group'] as String
          : 'General',
      equipment: nestedMap['equipment'] is String
          ? nestedMap['equipment'] as String
          : null,
      sets: sets,
      reps: reps,
      restSeconds: restSeconds,
    );
  }
}

class CustomPlanDay {
  const CustomPlanDay({
    this.id,
    required this.dayNumber,
    this.focus,
    required this.exercises,
  });

  final int? id;
  final int dayNumber;
  final String? focus;
  final List<CustomPlanExercise> exercises;

  CustomPlanDay copyWith({
    int? dayNumber,
    String? focus,
    List<CustomPlanExercise>? exercises,
  }) {
    return CustomPlanDay(
      id: id,
      dayNumber: dayNumber ?? this.dayNumber,
      focus: focus ?? this.focus,
      exercises: exercises ?? this.exercises,
    );
  }

  Map<String, Object?> toPayload() {
    final trimmedFocus = focus?.trim();
    return {
      if (trimmedFocus != null && trimmedFocus.isNotEmpty) 'focus': trimmedFocus,
      'exercises': exercises.map((e) => e.toPayload()).toList(),
    };
  }

  factory CustomPlanDay.fromJson(Map<String, dynamic> json) {
    final dayNumber = json['day_number'];
    final rawExercises = json['exercises'];
    if (dayNumber is! int || rawExercises is! List) {
      throw const FormatException('CustomPlanDay response is invalid.');
    }
    return CustomPlanDay(
      id: json['id'] is int ? json['id'] as int : null,
      dayNumber: dayNumber,
      focus: json['focus'] is String ? json['focus'] as String : null,
      exercises: rawExercises
          .map((e) => CustomPlanExercise.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class CustomWorkoutPlan {
  const CustomWorkoutPlan({
    required this.id,
    required this.title,
    required this.days,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String title;
  final List<CustomPlanDay> days;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory CustomWorkoutPlan.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final rawDays = json['days'];
    if (id is! int || rawDays is! List) {
      throw const FormatException('CustomWorkoutPlan response is invalid.');
    }
    return CustomWorkoutPlan(
      id: id,
      title: json['title'] is String ? json['title'] as String : 'Custom Plan',
      days: rawDays
          .map((d) => CustomPlanDay.fromJson(d as Map<String, dynamic>))
          .toList(),
      createdAt: json['created_at'] is String
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] is String
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }
}
