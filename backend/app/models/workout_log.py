"""
models/workout_log.py — Records of actual workouts performed.

WorkoutLog   — one completed session (date + plan reference, optional)
  SetLog     — one set within that session (exercise, reps, weight)
"""

from datetime import datetime, timezone
from ..extensions import db


class WorkoutLog(db.Model):
    __tablename__ = "workout_logs"
    __table_args__ = (
        db.CheckConstraint(
            "NOT (plan_session_id IS NOT NULL AND custom_plan_day_id IS NOT NULL)",
            name="ck_workout_logs_single_plan_source",
        ),
    )

    id = db.Column(db.Integer, primary_key=True)
    user_id = db.Column(
        db.Integer, db.ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    # Optional: which plan session this log corresponds to.
    plan_session_id = db.Column(
        db.Integer, db.ForeignKey("plan_sessions.id", ondelete="SET NULL"),
        nullable=True
    )
    custom_plan_day_id = db.Column(
        db.Integer,
        db.ForeignKey("custom_plan_days.id", ondelete="SET NULL"),
        nullable=True,
        index=True,
    )
    logged_at = db.Column(db.DateTime, default=lambda: datetime.now(timezone.utc))
    duration_minutes = db.Column(db.Integer, nullable=True)
    notes = db.Column(db.Text, nullable=True)

    # Relationships
    user = db.relationship("User", back_populates="workout_logs")
    plan_session = db.relationship("PlanSession")
    custom_plan_day = db.relationship("CustomPlanDay")
    set_logs = db.relationship(
        "SetLog", back_populates="log", cascade="all, delete-orphan"
    )

    def _resolve_workout_name(self) -> str:
        if self.plan_session is not None:
            focus = (self.plan_session.focus or "").strip()
            plan_name = (
                (self.plan_session.plan.name or "").strip()
                if self.plan_session.plan is not None
                else ""
            )
            if focus and plan_name:
                return f"{plan_name} · {focus}"
            if focus or plan_name:
                return focus or plan_name
        if self.custom_plan_day is not None:
            focus = (self.custom_plan_day.focus or "").strip()
            plan_title = (
                (self.custom_plan_day.plan.title or "").strip()
                if self.custom_plan_day.plan is not None
                else ""
            )
            if plan_title and focus:
                return f"{plan_title} · {focus}"
            if plan_title or focus:
                return plan_title or focus
        return "Workout"

    def to_dict(self, include_sets: bool = True):
        data = {
            "id": self.id,
            "user_id": self.user_id,
            "plan_session_id": self.plan_session_id,
            "custom_plan_day_id": self.custom_plan_day_id,
            "workout_name": self._resolve_workout_name(),
            "logged_at": self.logged_at.isoformat() if self.logged_at else None,
            "duration_minutes": self.duration_minutes,
            "notes": self.notes,
        }
        if include_sets:
            data["sets"] = [s.to_dict() for s in self.set_logs]
        return data


class SetLog(db.Model):
    """One set performed during a logged workout."""
    __tablename__ = "set_logs"
    __table_args__ = (
        db.CheckConstraint(
            "(exercise_id IS NOT NULL AND custom_exercise_id IS NULL) OR "
            "(exercise_id IS NULL AND custom_exercise_id IS NOT NULL)",
            name="ck_set_logs_single_exercise_source",
        ),
    )

    id = db.Column(db.Integer, primary_key=True)
    log_id = db.Column(
        db.Integer, db.ForeignKey("workout_logs.id", ondelete="CASCADE"), nullable=False
    )
    exercise_id = db.Column(
        db.Integer, db.ForeignKey("exercises.id", ondelete="CASCADE"), nullable=True
    )
    custom_exercise_id = db.Column(
        db.Integer,
        db.ForeignKey("custom_exercises.id", ondelete="RESTRICT"),
        nullable=True,
        index=True,
    )
    set_number = db.Column(db.Integer, nullable=False)
    reps_completed = db.Column(db.Integer, nullable=True)
    weight_kg = db.Column(db.Float, nullable=True)       # 0 = bodyweight
    duration_seconds = db.Column(db.Integer, nullable=True)  # for timed sets
    rpe = db.Column(db.Integer, nullable=True)           # Rate of Perceived Exertion 1-10

    # Relationships
    log = db.relationship("WorkoutLog", back_populates="set_logs")
    exercise = db.relationship("Exercise", back_populates="set_logs")
    custom_exercise = db.relationship("CustomExercise")

    def to_dict(self):
        is_custom = self.custom_exercise_id is not None
        exercise_name = (
            (self.custom_exercise.name if self.custom_exercise else None)
            if is_custom
            else (self.exercise.name if self.exercise else None)
        )
        return {
            "id": self.id,
            "exercise_id": self.exercise_id,
            "custom_exercise_id": self.custom_exercise_id,
            "source": "custom" if is_custom else "public",
            "exercise_name": exercise_name,
            "set_number": self.set_number,
            "reps_completed": self.reps_completed,
            "weight_kg": self.weight_kg,
            "duration_seconds": self.duration_seconds,
            "rpe": self.rpe,
        }
