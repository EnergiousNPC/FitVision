"""
models/custom_exercise.py — User-owned private custom exercises.
"""

from datetime import datetime, timezone

from ..extensions import db


class CustomExercise(db.Model):
    __tablename__ = "custom_exercises"

    id = db.Column(db.Integer, primary_key=True)
    user_id = db.Column(
        db.Integer,
        db.ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    name = db.Column(db.String(150), nullable=False)
    muscle_group = db.Column(db.String(50), nullable=False, index=True)
    equipment = db.Column(db.String(100), nullable=True)
    instructions = db.Column(db.Text, nullable=True)
    description = db.Column(db.Text, nullable=True)
    video_url = db.Column(db.String(255), nullable=True)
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

    def to_dict(self):
        return {
            "id": self.id,
            "user_id": self.user_id,
            "name": self.name,
            "muscle_group": self.muscle_group,
            "equipment": self.equipment,
            "instructions": self.instructions,
            "description": self.description,
            "video_url": self.video_url,
            "created_at": self.created_at.isoformat() if self.created_at else None,
            "updated_at": self.updated_at.isoformat() if self.updated_at else None,
        }

    def __repr__(self):
        return f"<CustomExercise {self.name} (user_id={self.user_id})>"
