class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.category,
    required this.difficulty,
    required this.description,
    required this.targetMuscles,
    required this.instructions,
  });

  final String id;
  final String name;
  final String category;
  final String difficulty;
  final String description;
  final List<String> targetMuscles;
  final List<String> instructions;
}
