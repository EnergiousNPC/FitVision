"""
models/workout_plan.py — Workout plan and its sessions/exercises.

Three-table hierarchy:
  WorkoutPlan   — the overall plan (e.g., "8-week strength plan")
    PlanSession — one training day (e.g., Day 1 – Upper Body)
      PlanExercise — one exercise within that session (sets × reps)
"""

from datetime import datetime, timezone
from ..extensions import db


class WorkoutPlan(db.Model):
    __tablename__ = "workout_plans"

    id = db.Column(db.Integer, primary_key=True)
    user_id = db.Column(
        db.Integer, db.ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    name = db.Column(db.String(150), nullable=False)
    goal = db.Column(db.String(50), nullable=True)           # mirrors profile goal
    experience_level = db.Column(db.String(20), nullable=True)
    days_per_week = db.Column(db.Integer, nullable=True)
    # The AI explanation of the plan (populated by ai_explainer stub).
    ai_explanation = db.Column(db.Text, nullable=True)
    created_at = db.Column(db.DateTime, default=lambda: datetime.now(timezone.utc))

    # Relationships
    user = db.relationship("User", back_populates="workout_plans")
    sessions = db.relationship(
        "PlanSession", back_populates="plan", cascade="all, delete-orphan",
        order_by="PlanSession.day_number"
    )

    def to_dict(self, include_sessions: bool = False):
        data = {
            "id": self.id,
            "user_id": self.user_id,
            "name": self.name,
            "goal": self.goal,
            "experience_level": self.experience_level,
            "days_per_week": self.days_per_week,
            "ai_explanation": self.ai_explanation,
            "created_at": self.created_at.isoformat() if self.created_at else None,
        }
        if include_sessions:
            data["sessions"] = [s.to_dict(include_exercises=True) for s in self.sessions]
        return data


class PlanSession(db.Model):
    """One training day within a plan."""
    __tablename__ = "plan_sessions"

    id = db.Column(db.Integer, primary_key=True)
    plan_id = db.Column(
        db.Integer, db.ForeignKey("workout_plans.id", ondelete="CASCADE"), nullable=False
    )
    day_number = db.Column(db.Integer, nullable=False)   # 1-indexed
    focus = db.Column(db.String(100), nullable=True)     # e.g., "Upper Body"

    # Relationships
    plan = db.relationship("WorkoutPlan", back_populates="sessions")
    exercises = db.relationship(
        "PlanExercise", back_populates="session", cascade="all, delete-orphan",
        order_by="PlanExercise.order"
    )

    def to_dict(self, include_exercises: bool = False):
        data = {
            "id": self.id,
            "day_number": self.day_number,
            "focus": self.focus,
        }
        if include_exercises:
            data["exercises"] = [e.to_dict() for e in self.exercises]
        return data


class PlanExercise(db.Model):
    """An exercise slot in a specific session."""
    __tablename__ = "plan_exercises"

    id = db.Column(db.Integer, primary_key=True)
    session_id = db.Column(
        db.Integer, db.ForeignKey("plan_sessions.id", ondelete="CASCADE"), nullable=False
    )
    exercise_id = db.Column(
        db.Integer, db.ForeignKey("exercises.id", ondelete="CASCADE"), nullable=False
    )
    order = db.Column(db.Integer, nullable=False, default=1)  # display order
    sets = db.Column(db.Integer, nullable=False, default=3)
    reps = db.Column(db.Integer, nullable=True)               # None = duration-based
    duration_seconds = db.Column(db.Integer, nullable=True)   # alternative to reps
    rest_seconds = db.Column(db.Integer, nullable=False, default=60)
    notes = db.Column(db.String(255), nullable=True)

    # Relationships
    session = db.relationship("PlanSession", back_populates="exercises")
    exercise = db.relationship("Exercise", back_populates="plan_exercises")

    def to_dict(self):
        return {
            "id": self.id,
            "exercise": self.exercise.to_dict() if self.exercise else None,
            "order": self.order,
            "sets": self.sets,
            "reps": self.reps,
            "duration_seconds": self.duration_seconds,
            "rest_seconds": self.rest_seconds,
            "notes": self.notes,
        }
