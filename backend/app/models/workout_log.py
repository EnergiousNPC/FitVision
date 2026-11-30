"""
models/workout_log.py — Records of actual workouts performed.

WorkoutLog   — one completed session (date + plan reference, optional)
  SetLog     — one set within that session (exercise, reps, weight)
"""

from datetime import datetime, timezone
from ..extensions import db


class WorkoutLog(db.Model):
    __tablename__ = "workout_logs"

    id = db.Column(db.Integer, primary_key=True)
    user_id = db.Column(
        db.Integer, db.ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    # Optional: which plan session this log corresponds to.
    plan_session_id = db.Column(
        db.Integer, db.ForeignKey("plan_sessions.id", ondelete="SET NULL"),
        nullable=True
    )
    logged_at = db.Column(db.DateTime, default=lambda: datetime.now(timezone.utc))
    duration_minutes = db.Column(db.Integer, nullable=True)
    notes = db.Column(db.Text, nullable=True)

    # Relationships
    user = db.relationship("User", back_populates="workout_logs")
    set_logs = db.relationship(
        "SetLog", back_populates="log", cascade="all, delete-orphan"
    )

    def to_dict(self, include_sets: bool = True):
        data = {
            "id": self.id,
            "user_id": self.user_id,
            "plan_session_id": self.plan_session_id,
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

    id = db.Column(db.Integer, primary_key=True)
    log_id = db.Column(
        db.Integer, db.ForeignKey("workout_logs.id", ondelete="CASCADE"), nullable=False
    )
    exercise_id = db.Column(
        db.Integer, db.ForeignKey("exercises.id", ondelete="CASCADE"), nullable=False
    )
    set_number = db.Column(db.Integer, nullable=False)
    reps_completed = db.Column(db.Integer, nullable=True)
    weight_kg = db.Column(db.Float, nullable=True)       # 0 = bodyweight
    duration_seconds = db.Column(db.Integer, nullable=True)  # for timed sets
    rpe = db.Column(db.Integer, nullable=True)           # Rate of Perceived Exertion 1-10

    # Relationships
    log = db.relationship("WorkoutLog", back_populates="set_logs")
    exercise = db.relationship("Exercise", back_populates="set_logs")

    def to_dict(self):
        return {
            "id": self.id,
            "exercise_id": self.exercise_id,
            "exercise_name": self.exercise.name if self.exercise else None,
            "set_number": self.set_number,
            "reps_completed": self.reps_completed,
            "weight_kg": self.weight_kg,
            "duration_seconds": self.duration_seconds,
            "rpe": self.rpe,
        }
