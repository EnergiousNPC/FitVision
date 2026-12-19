class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    String? muscleGroup,
    String? category,
    required this.difficulty,
    this.equipment = 'Bodyweight',
    this.equipmentId,
    this.description,
    this.instructions,
    this.videoUrl,
    List<String>? targetMuscles,
  })  : muscleGroup = muscleGroup ?? category ?? 'General',
        targetMuscles = targetMuscles ?? const [];

  final Object id;
  final String name;
  final String muscleGroup;
  final String difficulty;
  final String equipment;
  final int? equipmentId;
  final String? description;
  final Object? instructions;
  final String? videoUrl;
  final List<String> targetMuscles;

  factory Exercise.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! int) {
      throw const FormatException('Exercise response has an invalid id.');
    }
    return Exercise(
      id: id,
      name: json['name'] is String ? json['name'] as String : 'Exercise',
      muscleGroup: json['muscle_group'] is String
          ? json['muscle_group'] as String
          : 'General',
      difficulty: json['difficulty'] is String
          ? json['difficulty'] as String
          : 'Beginner',
      equipment: json['equipment'] is String
          ? json['equipment'] as String
          : 'Bodyweight',
      equipmentId: json['equipment_id'] is int
          ? json['equipment_id'] as int
          : null,
      description: json['description'] is String
          ? json['description'] as String
          : null,
      instructions: json['instructions'] is String
          ? json['instructions'] as String
          : null,
      videoUrl: json['video_url'] is String
          ? json['video_url'] as String
          : null,
    );
  }
}
