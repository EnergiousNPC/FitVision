"""
models/photo_assessment.py — Stub for optional photo analysis feature.

IMPORTANT ETHICAL CONSTRAINTS (enforced at the route level, documented here):
  - This feature NEVER claims to measure body-fat percentage.
  - This feature NEVER provides health diagnoses.
  - This feature NEVER provides overall fitness assessments.
  - Photos are stored temporarily and deleted after processing.
  - Users must give explicit consent before uploading.

The feature is a placeholder until MediaPipe / a vision model is integrated.
See routes/photos.py (TODO) and services/photo_analyzer.py (TODO).
"""

from datetime import datetime, timezone
from ..extensions import db


class PhotoAssessment(db.Model):
    __tablename__ = "photo_assessments"

    id = db.Column(db.Integer, primary_key=True)
    user_id = db.Column(
        db.Integer, db.ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    # Relative path inside UPLOAD_FOLDER — never expose full server path.
    photo_path = db.Column(db.String(500), nullable=True)
    # 'pending', 'processed', 'failed', 'deleted'
    status = db.Column(db.String(20), default="pending", nullable=False)
    # What limited observations were made (posture hints only, no diagnoses).
    observations = db.Column(db.Text, nullable=True)
    # Disclaimer shown to the user alongside the result.
    disclaimer = db.Column(
        db.Text,
        default=(
            "This analysis is for general guidance only. "
            "It is not a medical assessment and makes no claims about "
            "body composition, health status, or fitness level."
        ),
        nullable=False,
    )
    created_at = db.Column(db.DateTime, default=lambda: datetime.now(timezone.utc))

    # Relationship
    user = db.relationship("User", back_populates="photo_assessments")

    def to_dict(self):
        return {
            "id": self.id,
            "status": self.status,
            "observations": self.observations,
            "disclaimer": self.disclaimer,
            "created_at": self.created_at.isoformat() if self.created_at else None,
        }
