"""
models/user.py — User account model.

Stores credentials only. Personal data (height, weight, goals) lives
in FitnessProfile so the two concerns stay separate and deletion is easy.
"""

from datetime import datetime, timezone
from ..extensions import db


class User(db.Model):
    __tablename__ = "users"
    __table_args__ = (
        db.UniqueConstraint(
            "email", "auth_provider", name="uq_users_email_auth_provider"
        ),
    )

    id = db.Column(db.Integer, primary_key=True)
    email = db.Column(db.String(255), nullable=False, index=True)
    username = db.Column(db.String(80), unique=True, nullable=False)
    auth_provider = db.Column(
        db.String(20), nullable=False, default="local", server_default="local"
    )
    google_sub = db.Column(db.String(255), unique=True, nullable=True)
    # Store bcrypt hash for local accounts; nullable for OAuth-only accounts.
    password_hash = db.Column(db.String(255), nullable=True)
    created_at = db.Column(db.DateTime, default=lambda: datetime.now(timezone.utc))
    updated_at = db.Column(
        db.DateTime,
        default=lambda: datetime.now(timezone.utc),
        onupdate=lambda: datetime.now(timezone.utc),
    )

    # ── Relationships ─────────────────────────────────────────────────────
    # cascade="all, delete-orphan" means deleting a User removes all related rows.
    profile = db.relationship(
        "FitnessProfile", back_populates="user", uselist=False,
        cascade="all, delete-orphan"
    )
    user_equipment = db.relationship(
        "UserEquipment", back_populates="user", cascade="all, delete-orphan"
    )
    workout_plans = db.relationship(
        "WorkoutPlan", back_populates="user", cascade="all, delete-orphan"
    )
    workout_logs = db.relationship(
        "WorkoutLog", back_populates="user", cascade="all, delete-orphan"
    )
    photo_assessments = db.relationship(
        "PhotoAssessment", back_populates="user", cascade="all, delete-orphan"
    )
    feedback = db.relationship(
        "UserFeedback", back_populates="user", cascade="all, delete-orphan"
    )

    def to_dict(self):
        """Serialise to a safe dictionary — never include password_hash."""
        return {
            "id": self.id,
            "email": self.email,
            "username": self.username,
            "created_at": self.created_at.isoformat() if self.created_at else None,
        }

    def __repr__(self):
        return f"<User {self.username}>"
