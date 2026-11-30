"""
models/user_feedback.py — User ratings and comments on workout plans.

Stored so students can later build a feedback loop that improves
the workout engine's recommendations.
"""

from datetime import datetime, timezone
from ..extensions import db


class UserFeedback(db.Model):
    __tablename__ = "user_feedback"

    id = db.Column(db.Integer, primary_key=True)
    user_id = db.Column(
        db.Integer, db.ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    plan_id = db.Column(
        db.Integer, db.ForeignKey("workout_plans.id", ondelete="CASCADE"),
        nullable=True
    )
    # 1–5 star rating
    rating = db.Column(db.Integer, nullable=True)
    comment = db.Column(db.Text, nullable=True)
    created_at = db.Column(db.DateTime, default=lambda: datetime.now(timezone.utc))

    # Relationship
    user = db.relationship("User", back_populates="feedback")

    def to_dict(self):
        return {
            "id": self.id,
            "plan_id": self.plan_id,
            "rating": self.rating,
            "comment": self.comment,
            "created_at": self.created_at.isoformat() if self.created_at else None,
        }
