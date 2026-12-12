"""
models/fitness_profile.py — User health / goal data.

Separated from User so auth data and personal data can evolve
independently, and so account deletion is a single cascade.

IMPORTANT: This model stores self-reported data only. The app never
infers health status, diagnoses, or body-fat percentage from it.
"""

from datetime import datetime, timezone
from ..extensions import db


class FitnessProfile(db.Model):
    __tablename__ = "fitness_profiles"

    id = db.Column(db.Integer, primary_key=True)
    user_id = db.Column(
        db.Integer, db.ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False, unique=True
    )

    # ── Physical info (self-reported) ─────────────────────────────────────
    height_cm = db.Column(db.Float, nullable=True)   # centimetres
    weight_kg = db.Column(db.Float, nullable=True)   # kilograms

    # ── Goals ─────────────────────────────────────────────────────────────
    # Allowed values: 'lose_weight', 'build_muscle', 'improve_endurance', 'maintain'
    goal = db.Column(db.String(50), nullable=True, default="maintain")

    # ── Experience ────────────────────────────────────────────────────────
    # Allowed values: 'beginner', 'intermediate', 'advanced'
    experience_level = db.Column(db.String(20), nullable=True, default="beginner")

    # ── Schedule ──────────────────────────────────────────────────────────
    days_per_week = db.Column(db.Integer, nullable=True, default=3)  # 1–7
    session_duration_minutes = db.Column(db.Integer, nullable=True, default=45)

    # ── Timestamps ───────────────────────────────────────────────────────
    created_at = db.Column(db.DateTime, default=lambda: datetime.now(timezone.utc))
    updated_at = db.Column(
        db.DateTime,
        default=lambda: datetime.now(timezone.utc),
        onupdate=lambda: datetime.now(timezone.utc),
    )

    # ── Relationship ──────────────────────────────────────────────────────
    user = db.relationship("User", back_populates="profile")

    def to_dict(self):
        return {
            "id": self.id,
            "user_id": self.user_id,
            "height_cm": self.height_cm,
            "weight_kg": self.weight_kg,
            "goal": self.goal,
            "experience_level": self.experience_level,
            "days_per_week": self.days_per_week,
            "session_duration_minutes": self.session_duration_minutes,
            "updated_at": self.updated_at.isoformat() if self.updated_at else None,
        }

    def __repr__(self):
        return f"<FitnessProfile user_id={self.user_id} goal={self.goal}>"
