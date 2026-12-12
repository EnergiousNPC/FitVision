"""
routes/profile.py — Fitness profile endpoints.

GET  /api/profile          — return current user's profile
PUT  /api/profile          — update profile fields (partial update OK)
PUT  /api/profile/equipment — replace user's equipment list

All routes require a valid JWT.
"""

from flask import Blueprint, request
from flask_jwt_extended import jwt_required, get_jwt_identity
from ..extensions import db
from ..models.fitness_profile import FitnessProfile
from ..models.equipment import Equipment, UserEquipment
from ..utils.responses import success, error

profile_bp = Blueprint("profile", __name__)

# ── Allowed values (validated on write) ──────────────────────────────────────
VALID_GOALS = {"lose_weight", "build_muscle", "improve_endurance", "maintain"}
VALID_LEVELS = {"beginner", "intermediate", "advanced"}
VALID_SESSION_DURATIONS = {15, 30, 45, 60, 90}


@profile_bp.route("", methods=["GET"])
@jwt_required()
def get_profile():
    """Return the authenticated user's fitness profile."""
    user_id = int(get_jwt_identity())
    profile = FitnessProfile.query.filter_by(user_id=user_id).first()
    if not profile:
        return error("Profile not found.", 404)

    # Also include the user's current equipment list for convenience.
    equip_rows = UserEquipment.query.filter_by(user_id=user_id).all()
    equipment = [row.equipment.to_dict() for row in equip_rows if row.equipment]

    data = profile.to_dict()
    data["equipment"] = equipment
    return success(data)


@profile_bp.route("", methods=["PUT"])
@jwt_required()
def update_profile():
    """
    Update the authenticated user's fitness profile.

    Accepts a partial JSON body — only provided fields are updated.
    Allowed fields: height_cm, weight_kg, goal, experience_level, days_per_week,
    session_duration_minutes
    """
    user_id = int(get_jwt_identity())
    profile = FitnessProfile.query.filter_by(user_id=user_id).first()
    if not profile:
        # Create profile if missing (shouldn't happen after register, but be safe).
        profile = FitnessProfile(user_id=user_id)
        db.session.add(profile)

    data = request.get_json(silent=True) or {}

    # ── Validate and apply each field ─────────────────────────────────────
    if "height_cm" in data:
        h = data["height_cm"]
        if h is not None and not (50 <= float(h) <= 300):
            return error("height_cm must be between 50 and 300.", 400)
        profile.height_cm = float(h) if h is not None else None

    if "weight_kg" in data:
        w = data["weight_kg"]
        if w is not None and not (20 <= float(w) <= 500):
            return error("weight_kg must be between 20 and 500.", 400)
        profile.weight_kg = float(w) if w is not None else None

    if "goal" in data:
        if data["goal"] not in VALID_GOALS:
            return error(f"goal must be one of {sorted(VALID_GOALS)}.", 400)
        profile.goal = data["goal"]

    if "experience_level" in data:
        if data["experience_level"] not in VALID_LEVELS:
            return error(f"experience_level must be one of {sorted(VALID_LEVELS)}.", 400)
        profile.experience_level = data["experience_level"]

    if "days_per_week" in data:
        days = int(data["days_per_week"])
        if not (1 <= days <= 7):
            return error("days_per_week must be between 1 and 7.", 400)
        profile.days_per_week = days

    if "session_duration_minutes" in data:
        duration = data["session_duration_minutes"]
        if (
            not isinstance(duration, int)
            or isinstance(duration, bool)
            or duration not in VALID_SESSION_DURATIONS
        ):
            allowed = sorted(VALID_SESSION_DURATIONS)
            return error(
                f"session_duration_minutes must be one of {allowed}.",
                400,
            )
        profile.session_duration_minutes = duration

    db.session.commit()
    return success(profile.to_dict())


@profile_bp.route("/equipment", methods=["PUT"])
@jwt_required()
def update_equipment():
    """
    Replace the user's equipment list.

    Expects JSON: { "equipment_ids": [1, 2, 3] }
    Passing an empty list clears all equipment (bodyweight only).
    """
    user_id = int(get_jwt_identity())
    data = request.get_json(silent=True) or {}
    ids = data.get("equipment_ids", [])

    if not isinstance(ids, list):
        return error("equipment_ids must be a list of integers.", 400)

    # Validate that all IDs exist.
    for eq_id in ids:
        if not Equipment.query.get(eq_id):
            return error(f"Equipment with id={eq_id} does not exist.", 404)

    # Replace: delete current rows, insert new ones.
    UserEquipment.query.filter_by(user_id=user_id).delete()
    for eq_id in ids:
        db.session.add(UserEquipment(user_id=user_id, equipment_id=int(eq_id)))

    db.session.commit()

    # Return the updated equipment list.
    equip_rows = UserEquipment.query.filter_by(user_id=user_id).all()
    return success([row.equipment.to_dict() for row in equip_rows if row.equipment])
