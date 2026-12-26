enum WorkoutStartStatus {
  eligible,
  completed,
  future,
}

class WorkoutStartEligibility {
  const WorkoutStartEligibility({
    required this.status,
    required this.reason,
  });

  final WorkoutStartStatus status;
  final String reason;

  bool get canStart => status == WorkoutStartStatus.eligible;
}

/// Evaluates whether a scheduled workout day can be started.
///
/// Rules:
/// - Past or today's scheduled workout: eligible if not yet completed.
/// - Future scheduled workout: blocked (`future`).
/// - Already completed workout: blocked (`completed`).
WorkoutStartEligibility evaluateWorkoutStartEligibility({
  required DateTime scheduledDate,
  required DateTime today,
  required bool isCompleted,
}) {
  if (isCompleted) {
    return const WorkoutStartEligibility(
      status: WorkoutStartStatus.completed,
      reason: 'This workout has already been completed.',
    );
  }

  final scheduledDay = DateTime(
    scheduledDate.year,
    scheduledDate.month,
    scheduledDate.day,
  );
  final currentDay = DateTime(today.year, today.month, today.day);

  if (scheduledDay.isAfter(currentDay)) {
    return const WorkoutStartEligibility(
      status: WorkoutStartStatus.future,
      reason: 'Future scheduled workouts cannot be started early.',
    );
  }

  return const WorkoutStartEligibility(
    status: WorkoutStartStatus.eligible,
    reason: '',
  );
}
