"""
services/workout_engine.py — Rules-based workout plan generator.

Architecture:
  - generate_plan() is the public interface called by routes/plans.py.
  - It applies a decision table (goal × experience → volume/intensity rules)
    to select appropriate exercises from the database.
  - The plan explainer describes the plan without changing its structured data.

Rules implemented:
  1. Days per week determines session split (full-body / upper-lower / PPL).
  2. Experience level sets default sets, reps, and rest periods.
  3. Goal adjusts rep ranges (strength: 3–6, hypertrophy: 8–12, endurance: 15+).
  4. Equipment filter: only exercises whose equipment the user owns are selected.
  5. Volume cap: max 6 exercises per session (safety).
  6. Session duration limits exercise count, within the experience-level cap.
"""

import random
from typing import List, Dict, Any
from ..models.exercise import Exercise

# ── Volume rules by experience ────────────────────────────────────────────────
EXPERIENCE_DEFAULTS = {
    "beginner":     {"sets": 3, "rest_seconds": 90,  "max_exercises": 4},
    "intermediate": {"sets": 4, "rest_seconds": 75,  "max_exercises": 5},
    "advanced":     {"sets": 4, "rest_seconds": 60,  "max_exercises": 6},
}

# ── Rep ranges by goal ────────────────────────────────────────────────────────
GOAL_REPS = {
    "build_muscle":      {"reps": 10, "label": "Hypertrophy"},
    "lose_weight":       {"reps": 15, "label": "Endurance / Fat Loss"},
    "improve_endurance": {"reps": 20, "label": "Endurance"},
    "maintain":          {"reps": 12, "label": "General Fitness"},
}

SESSION_DURATION_EXERCISES = {
    15: 2,
    30: 3,
    45: 4,
    60: 5,
    90: 6,
}

# ── Session split templates ───────────────────────────────────────────────────
# Each entry is a list of (day_number, focus, [muscle_groups_to_target])
SPLITS = {
    1: [(1, "Full Body", ["chest", "back", "legs", "shoulders", "core"])],
    2: [(1, "Upper Body", ["chest", "back", "shoulders", "arms"]),
        (2, "Lower Body + Core", ["legs", "core"])],
    3: [(1, "Push (Chest / Shoulders / Triceps)", ["chest", "shoulders", "arms"]),
        (2, "Pull (Back / Biceps)", ["back", "arms"]),
        (3, "Legs + Core", ["legs", "core"])],
    4: [(1, "Chest + Triceps", ["chest", "arms"]),
        (2, "Back + Biceps", ["back", "arms"]),
        (3, "Legs", ["legs"]),
        (4, "Shoulders + Core", ["shoulders", "core"])],
    5: [(1, "Chest", ["chest"]),
        (2, "Back", ["back"]),
        (3, "Legs", ["legs"]),
        (4, "Shoulders + Arms", ["shoulders", "arms"]),
        (5, "Core + Cardio", ["core", "cardio"])],
    6: [(1, "Push", ["chest", "shoulders", "arms"]),
        (2, "Pull", ["back", "arms"]),
        (3, "Legs", ["legs"]),
        (4, "Push (Light)", ["chest", "shoulders"]),
        (5, "Pull (Light)", ["back"]),
        (6, "Core + Cardio", ["core", "cardio"])],
    7: [(1, "Chest", ["chest"]),
        (2, "Back", ["back"]),
        (3, "Legs", ["legs"]),
        (4, "Shoulders", ["shoulders"]),
        (5, "Arms + Core", ["arms", "core"]),
        (6, "Full Body", ["chest", "back", "legs", "core"]),
        (7, "Active Recovery / Cardio", ["cardio"])],
}


def _get_eligible_exercises(
    muscle_groups: List[str],
    difficulty: str,
    equipment_ids: List[int],
    max_count: int,
) -> List[Dict[str, Any]]:
    """
    Query the database for exercises matching the given muscle groups,
    difficulty, and equipment availability.

    Bodyweight exercises (equipment_id IS NULL) are always eligible.
    """
    query = Exercise.query.filter(
        Exercise.muscle_group.in_(muscle_groups),
        Exercise.difficulty == difficulty,
    )

    # Filter: bodyweight exercises OR exercises the user has equipment for.
    from sqlalchemy import or_, and_
    query = query.filter(
        or_(
            Exercise.equipment_id.is_(None),
            Exercise.equipment_id.in_(equipment_ids) if equipment_ids else and_(False),
        )
    )

    exercises = query.all()
    random.shuffle(exercises)
    selected = exercises[:max_count]

    return [{"exercise_id": ex.id, "exercise_name": ex.name} for ex in selected]


def generate_plan(
    goal: str,
    experience: str,
    days_per_week: int,
    equipment_ids: List[int],
    session_duration_minutes: int = 45,
) -> Dict[str, Any]:
    """
    Build a raw plan dictionary using the rules-based engine.

    :param goal:         User's fitness goal (see GOAL_REPS keys).
    :param experience:   User's experience level (see EXPERIENCE_DEFAULTS keys).
    :param days_per_week: How many training days per week (1–7).
    :param equipment_ids: List of Equipment PKs the user owns (empty = bodyweight).
    :param session_duration_minutes: Target workout duration (15, 30, 45, 60, or 90).
    :returns: Plan dict with structure:
              {
                "name": str,
                "sessions": [
                  {
                    "day_number": int,
                    "focus": str,
                    "exercises": [
                      {
                        "exercise_id": int,
                        "sets": int,
                        "reps": int,
                        "rest_seconds": int,
                      },
                      ...
                    ]
                  },
                  ...
                ]
              }
    :raises ValueError: if experience or goal is unrecognised.
    """
    if experience not in EXPERIENCE_DEFAULTS:
        raise ValueError(f"Unknown experience level: {experience}")
    if goal not in GOAL_REPS:
        raise ValueError(f"Unknown goal: {goal}")
    if session_duration_minutes not in SESSION_DURATION_EXERCISES:
        raise ValueError(
            f"Unsupported session duration: {session_duration_minutes}. "
            f"Choose one of {sorted(SESSION_DURATION_EXERCISES)}."
        )

    # Clamp days to the range we have templates for.
    days = max(1, min(days_per_week, 7))

    defaults = EXPERIENCE_DEFAULTS[experience]
    goal_info = GOAL_REPS[goal]
    split = SPLITS[days]
    max_exercises = min(
        defaults["max_exercises"],
        SESSION_DURATION_EXERCISES[session_duration_minutes],
    )

    plan_name = (
        f"{experience.capitalize()} {goal_info['label']} Plan "
        f"({days} day{'s' if days > 1 else ''}/week)"
    )

    sessions = []
    for day_num, focus, muscles in split:
        exercises = _get_eligible_exercises(
            muscle_groups=muscles,
            difficulty=experience,
            equipment_ids=equipment_ids,
            max_count=max_exercises,
        )

        # Attach volume parameters from the rules.
        for ex in exercises:
            ex["sets"] = defaults["sets"]
            ex["reps"] = goal_info["reps"]
            ex["rest_seconds"] = defaults["rest_seconds"]
            ex["notes"] = None

        sessions.append({
            "day_number": day_num,
            "focus": focus,
            "exercises": exercises,
        })

    return {"name": plan_name, "sessions": sessions}
