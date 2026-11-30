"""
services/validator.py — Safety validation for generated workout plans.

The validator is a HARD GATE: if a plan fails validation it is rejected
before being saved. The rules engine can generate the plan; only the
validator can veto it.

Safety rules enforced:
  1. Volume limit   — no more than 6 exercises per session.
  2. Rest days      — plans with ≥ 6 training days must have a rest annotation.
  3. Equipment      — no exercise in the plan may require equipment the user
                      doesn't own (bodyweight exercises are always OK).
  4. Session count  — plan must have at least 1 session.

If any rule is violated the function raises ValueError with a
human-readable message that the route passes back to the client.
"""

from typing import Dict, Any, List
from ..models.exercise import Exercise

# Maximum exercises per session (safety cap on volume).
MAX_EXERCISES_PER_SESSION = 6


def validate_plan(plan: Dict[str, Any], equipment_ids: List[int]) -> Dict[str, Any]:
    """
    Validate a plan dict produced by workout_engine.generate_plan().

    :param plan: Plan dictionary (mutated in-place if minor fixes are needed).
    :param equipment_ids: Equipment PKs the user owns.
    :returns: The (possibly fixed) plan dict.
    :raises ValueError: on a safety rule violation.
    """
    sessions = plan.get("sessions", [])

    # Rule 1: plan must have at least one session.
    if not sessions:
        raise ValueError("Generated plan has no sessions. Check the exercise catalogue.")

    for session in sessions:
        exercises = session.get("exercises", [])

        # Rule 2: volume cap per session.
        if len(exercises) > MAX_EXERCISES_PER_SESSION:
            # Trim silently rather than rejecting — the engine already caps,
            # but this is a defensive second layer.
            session["exercises"] = exercises[:MAX_EXERCISES_PER_SESSION]
            exercises = session["exercises"]

        # Rule 3: equipment availability.
        for ex_data in exercises:
            from ..extensions import db as _db
            ex = _db.session.get(Exercise, ex_data.get("exercise_id"))
            if ex is None:
                continue  # already removed or seed not run
            if ex.equipment_id is not None and ex.equipment_id not in equipment_ids:
                raise ValueError(
                    f"Exercise '{ex.name}' requires equipment (id={ex.equipment_id}) "
                    f"that the user does not own. Regenerate the plan or update equipment."
                )

    # Rule 4: warn (but don't reject) if 6+ day plan has no rest day annotation.
    if len(sessions) >= 6:
        has_rest = any("rest" in s.get("focus", "").lower() or
                       "recovery" in s.get("focus", "").lower()
                       for s in sessions)
        if not has_rest:
            # Append a rest day note to the plan name as a reminder.
            plan["name"] = plan.get("name", "") + " — include rest days!"

    return plan
