"""Build a beginner-friendly explanation from generated workout plan data."""

from typing import Dict, Any


def explain_plan(plan: Dict[str, Any]) -> str:
    """
    Create a short explanation using the plan's name, sessions, and exercises.

    :param plan: Plan dict from workout_engine / validator.
    :returns: Explanation string stored with the workout plan.
    """
    name = plan.get("name", "your plan")
    sessions = plan.get("sessions", [])
    num_sessions = len(sessions)
    focuses = [
        session["focus"]
        for session in sessions
        if isinstance(session, dict) and session.get("focus")
    ]
    exercise_count = sum(
        len(session.get("exercises", []))
        for session in sessions
        if isinstance(session, dict)
    )

    explanation = (
        f"Your plan, '{name}', includes {num_sessions} "
        f"training day{'s' if num_sessions != 1 else ''} per week. "
        f"It contains {exercise_count} exercises"
    )
    if focuses:
        explanation += f" across sessions focused on {', '.join(focuses)}"
    explanation += (
        ". Follow the listed sets and reps, and choose a weight that lets you "
        "complete each movement with good form."
    )
    return explanation
