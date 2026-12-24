"""
models/custom_workout_plan.py — User-created custom workout plans.
"""

from datetime import datetime, timezone

from ..extensions import db

CUSTOM_PLAN_MAX_DAYS = 7
CUSTOM_PLAN_DEFAULT_SETS = 3
CUSTOM_PLAN_DEFAULT_REPS = 10
CUSTOM_PLAN_DEFAULT_REST_SECONDS = 60


class CustomWorkoutPlan(db.Model):
    __tablename__ = "custom_workout_plans"

    id = db.Column(db.Integer, primary_key=True)
    user_id = db.Column(
        db.Integer,
        db.ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    title = db.Column(db.String(150), nullable=False)
    created_at = db.Column(
        db.DateTime,
        default=lambda: datetime.now(timezone.utc),
        nullable=False,
    )
    updated_at = db.Column(
        db.DateTime,
        default=lambda: datetime.now(timezone.utc),
        onupdate=lambda: datetime.now(timezone.utc),
        nullable=False,
    )

    days = db.relationship(
        "CustomPlanDay",
        back_populates="plan",
        cascade="all, delete-orphan",
        order_by="CustomPlanDay.day_number",
    )

    def to_summary_dict(self):
        return {
            "id": self.id,
            "title": self.title,
            "day_count": len(self.days),
            "created_at": self.created_at.isoformat() if self.created_at else None,
            "updated_at": self.updated_at.isoformat() if self.updated_at else None,
        }

    def to_dict(self):
        return {
            "id": self.id,
            "title": self.title,
            "days": [day.to_dict() for day in self.days],
            "created_at": self.created_at.isoformat() if self.created_at else None,
            "updated_at": self.updated_at.isoformat() if self.updated_at else None,
        }


class CustomPlanDay(db.Model):
    __tablename__ = "custom_plan_days"

    id = db.Column(db.Integer, primary_key=True)
    plan_id = db.Column(
        db.Integer,
        db.ForeignKey("custom_workout_plans.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    day_number = db.Column(db.Integer, nullable=False)
    focus = db.Column(db.String(100), nullable=True)
    created_at = db.Column(
        db.DateTime,
        default=lambda: datetime.now(timezone.utc),
        nullable=False,
    )
    updated_at = db.Column(
        db.DateTime,
        default=lambda: datetime.now(timezone.utc),
        onupdate=lambda: datetime.now(timezone.utc),
        nullable=False,
    )

    plan = db.relationship("CustomWorkoutPlan", back_populates="days")
    exercises = db.relationship(
        "CustomPlanExercise",
        back_populates="day",
        cascade="all, delete-orphan",
        order_by="CustomPlanExercise.exercise_order",
    )

    def to_dict(self):
        return {
            "id": self.id,
            "day_number": self.day_number,
            "focus": self.focus,
            "exercises": [ex.to_dict() for ex in self.exercises],
        }


class CustomPlanExercise(db.Model):
    __tablename__ = "custom_plan_exercises"
    __table_args__ = (
        db.CheckConstraint(
            "(public_exercise_id IS NOT NULL AND custom_exercise_id IS NULL) OR "
            "(public_exercise_id IS NULL AND custom_exercise_id IS NOT NULL)",
            name="ck_custom_plan_exercises_single_source",
        ),
    )

    id = db.Column(db.Integer, primary_key=True)
    day_id = db.Column(
        db.Integer,
        db.ForeignKey("custom_plan_days.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    public_exercise_id = db.Column(
        db.Integer,
        db.ForeignKey("exercises.id", ondelete="RESTRICT"),
        nullable=True,
    )
    custom_exercise_id = db.Column(
        db.Integer,
        db.ForeignKey("custom_exercises.id", ondelete="RESTRICT"),
        nullable=True,
    )
    exercise_order = db.Column(db.Integer, nullable=False)
    sets = db.Column(db.Integer, nullable=False, default=CUSTOM_PLAN_DEFAULT_SETS)
    reps = db.Column(db.Integer, nullable=False, default=CUSTOM_PLAN_DEFAULT_REPS)
    rest_seconds = db.Column(
        db.Integer,
        nullable=False,
        default=CUSTOM_PLAN_DEFAULT_REST_SECONDS,
    )

    day = db.relationship("CustomPlanDay", back_populates="exercises")
    public_exercise = db.relationship("Exercise")
    custom_exercise = db.relationship("CustomExercise")

    def to_dict(self):
        if self.public_exercise_id is not None:
            source = "public"
            exercise_id = self.public_exercise_id
            exercise_data = (
                self.public_exercise.to_dict() if self.public_exercise else None
            )
        else:
            source = "custom"
            exercise_id = self.custom_exercise_id
            exercise_data = (
                self.custom_exercise.to_dict() if self.custom_exercise else None
            )

        return {
            "id": self.id,
            "source": source,
            "exercise_id": exercise_id,
            "exercise_order": self.exercise_order,
            "sets": self.sets,
            "reps": self.reps,
            "rest_seconds": self.rest_seconds,
            "exercise": exercise_data,
        }
