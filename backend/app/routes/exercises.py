"""
routes/exercises.py — Exercise catalogue endpoints.

GET /api/exercises          — list exercises (filterable)
GET /api/exercises/<id>     — get one exercise by id
GET /api/exercises/equipment — list all equipment catalogue entries

Query params for list:
  ?muscle=chest          filter by muscle_group
  ?difficulty=beginner   filter by difficulty
  ?equipment_id=2        filter by equipment FK (0 or missing = any)
"""

from flask import Blueprint, request
from flask_jwt_extended import jwt_required
from ..models.exercise import Exercise
from ..models.equipment import Equipment
from ..utils.responses import success, error

exercises_bp = Blueprint("exercises", __name__)


@exercises_bp.route("", methods=["GET"])
@jwt_required()
def list_exercises():
    """
    Return all exercises, with optional filters.

    Query parameters:
      muscle      — target muscle group string
      difficulty  — 'beginner' | 'intermediate' | 'advanced'
      equipment_id — integer FK; pass 0 for bodyweight-only
    """
    query = Exercise.query

    muscle = request.args.get("muscle")
    if muscle:
        query = query.filter(Exercise.muscle_group == muscle.lower())

    difficulty = request.args.get("difficulty")
    if difficulty:
        query = query.filter(Exercise.difficulty == difficulty.lower())

    eq_id = request.args.get("equipment_id")
    if eq_id is not None:
        eq_id = int(eq_id)
        if eq_id == 0:
            # Bodyweight only
            query = query.filter(Exercise.equipment_id.is_(None))
        else:
            query = query.filter(Exercise.equipment_id == eq_id)

    exercises = query.order_by(Exercise.muscle_group, Exercise.name).all()
    return success([e.to_dict() for e in exercises])


@exercises_bp.route("/<int:exercise_id>", methods=["GET"])
@jwt_required()
def get_exercise(exercise_id: int):
    """Return a single exercise by its primary key."""
    ex = Exercise.query.get(exercise_id)
    if not ex:
        return error(f"Exercise with id={exercise_id} not found.", 404)
    return success(ex.to_dict())


@exercises_bp.route("/equipment", methods=["GET"])
@jwt_required()
def list_equipment():
    """Return the full equipment catalogue so users can select what they own."""
    items = Equipment.query.order_by(Equipment.name).all()
    return success([item.to_dict() for item in items])
