"""
models/equipment.py — Equipment catalogue and user-equipment junction.

Equipment is a shared catalogue (e.g., "Barbell", "Resistance Band").
UserEquipment records which catalogue items a given user owns.
"""

from ..extensions import db


class Equipment(db.Model):
    """Catalogue of available equipment types."""
    __tablename__ = "equipment"

    id = db.Column(db.Integer, primary_key=True)
    name = db.Column(db.String(100), unique=True, nullable=False)
    # Short description for the UI (e.g., "A straight metal bar …")
    description = db.Column(db.Text, nullable=True)

    # Many-to-many back-reference
    user_equipment = db.relationship("UserEquipment", back_populates="equipment")
    exercises = db.relationship("Exercise", back_populates="equipment_required")

    def to_dict(self):
        return {"id": self.id, "name": self.name, "description": self.description}

    def __repr__(self):
        return f"<Equipment {self.name}>"


class UserEquipment(db.Model):
    """Junction table: which equipment does each user own?"""
    __tablename__ = "user_equipment"

    id = db.Column(db.Integer, primary_key=True)
    user_id = db.Column(
        db.Integer, db.ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    equipment_id = db.Column(
        db.Integer, db.ForeignKey("equipment.id", ondelete="CASCADE"), nullable=False
    )

    # Prevent duplicate rows for the same user + equipment pair.
    __table_args__ = (
        db.UniqueConstraint("user_id", "equipment_id", name="uq_user_equipment"),
    )

    user = db.relationship("User", back_populates="user_equipment")
    equipment = db.relationship("Equipment", back_populates="user_equipment")

    def __repr__(self):
        return f"<UserEquipment user={self.user_id} equip={self.equipment_id}>"
