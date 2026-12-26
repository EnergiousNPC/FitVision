"""
models/body_weight_log.py — User body weight measurements over time.
"""

from datetime import datetime, timezone

from ..extensions import db

MIN_BODY_WEIGHT_KG = 20.0
MAX_BODY_WEIGHT_KG = 500.0


class BodyWeightLog(db.Model):
    __tablename__ = "body_weight_logs"
    __table_args__ = (
        db.UniqueConstraint(
            "user_id",
            "recorded_date",
            name="uq_body_weight_logs_user_date",
        ),
        db.CheckConstraint(
            f"weight_kg >= {int(MIN_BODY_WEIGHT_KG)} AND weight_kg <= {int(MAX_BODY_WEIGHT_KG)}",
            name="ck_body_weight_logs_positive_weight",
        ),
    )

    id = db.Column(db.Integer, primary_key=True)
    user_id = db.Column(
        db.Integer,
        db.ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
    )
    weight_kg = db.Column(db.Numeric(5, 2), nullable=False)
    recorded_date = db.Column(db.Date, nullable=False, index=True)
    note = db.Column(db.Text, nullable=True)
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
            "weight_kg": float(self.weight_kg) if self.weight_kg is not None else None,
            "recorded_date": (
                self.recorded_date.isoformat() if self.recorded_date else None
            ),
            "note": self.note,
            "created_at": self.created_at.isoformat() if self.created_at else None,
            "updated_at": self.updated_at.isoformat() if self.updated_at else None,
        }
