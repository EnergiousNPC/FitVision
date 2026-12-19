"""
models/exercise.py — Individual exercise catalogue entry.

Each exercise has a target muscle group, difficulty rating, required
equipment (nullable = bodyweight), and step-by-step instructions.

The workout engine queries this table to build plans. The catalogue
is populated by seed/seed_exercises.py.
"""

from ..extensions import db


class Exercise(db.Model):
    __tablename__ = "exercises"

    id = db.Column(db.Integer, primary_key=True)
    name = db.Column(db.String(150), unique=True, nullable=False)

    # e.g., 'chest', 'back', 'legs', 'shoulders', 'arms', 'core', 'cardio'
    muscle_group = db.Column(db.String(50), nullable=False, index=True)

    # 'beginner', 'intermediate', 'advanced'
    difficulty = db.Column(db.String(20), nullable=False, index=True)

    # FK to Equipment.id; NULL means no equipment needed (bodyweight).
    equipment_id = db.Column(
        db.Integer, db.ForeignKey("equipment.id", ondelete="SET NULL"),
        nullable=True
    )

    # Comma-separated step-by-step instructions.
    instructions = db.Column(db.Text, nullable=True)

    # Short description shown in the exercise list UI.
    description = db.Column(db.Text, nullable=True)

    # Optional YouTube demonstration video URL.
    video_url = db.Column(db.String(255), nullable=True)

    # Relationships
    equipment_required = db.relationship("Equipment", back_populates="exercises")
    plan_exercises = db.relationship("PlanExercise", back_populates="exercise")
    set_logs = db.relationship("SetLog", back_populates="exercise")

    def to_dict(self):
        return {
            "id": self.id,
            "name": self.name,
            "muscle_group": self.muscle_group,
            "difficulty": self.difficulty,
            "equipment": (
                self.equipment_required.name if self.equipment_required else "Bodyweight"
            ),
            "equipment_id": self.equipment_id,
            "instructions": self.instructions,
            "description": self.description,
            "video_url": self.video_url,
        }

    def __repr__(self):
        return f"<Exercise {self.name}>"
