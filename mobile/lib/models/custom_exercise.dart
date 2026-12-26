class CustomExercise {
  const CustomExercise({
    required this.id,
    required this.name,
    required this.muscleGroup,
    this.userId,
    this.equipment,
    this.instructions,
    this.description,
    this.videoUrl,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final int? userId;
  final String name;
  final String muscleGroup;
  final String? equipment;
  final String? instructions;
  final String? description;
  final String? videoUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory CustomExercise.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! int) {
      throw const FormatException('CustomExercise response has an invalid id.');
    }
    return CustomExercise(
      id: id,
      userId: json['user_id'] is int ? json['user_id'] as int : null,
      name: json['name'] is String ? json['name'] as String : 'Exercise',
      muscleGroup: json['muscle_group'] is String
          ? json['muscle_group'] as String
          : 'General',
      equipment: json['equipment'] is String
          ? json['equipment'] as String
          : null,
      instructions: json['instructions'] is String
          ? json['instructions'] as String
          : null,
      description: json['description'] is String
          ? json['description'] as String
          : null,
      videoUrl: json['video_url'] is String
          ? json['video_url'] as String
          : null,
      createdAt: json['created_at'] is String
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] is String
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }
}

