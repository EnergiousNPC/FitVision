"""
routes/my_exercises.py — Private user-owned custom exercise endpoints.

GET    /api/my-exercises       — list logged-in user's custom exercises
POST   /api/my-exercises       — create a custom exercise
GET    /api/my-exercises/<id>  — get an owned custom exercise
PUT    /api/my-exercises/<id>  — update an owned custom exercise
DELETE /api/my-exercises/<id>  — delete an owned custom exercise
"""

from urllib.parse import urlparse

from flask import Blueprint, request
from flask_jwt_extended import get_jwt_identity, jwt_required
from sqlalchemy.exc import IntegrityError

from ..extensions import db
from ..models.custom_exercise import CustomExercise
from ..models.custom_workout_plan import CustomPlanExercise
from ..models.workout_log import SetLog
from ..utils.responses import error, success

my_exercises_bp = Blueprint("my_exercises", __name__)


def _get_json_object():
    data = request.get_json(silent=True)
    if data is None:
        return {}, None
    if not isinstance(data, dict):
        return None, "Request body must be a JSON object."
    return data, None


def _validate_optional_url(raw_url):
    if raw_url is None:
        return None, None
    if not isinstance(raw_url, str):
        return None, "video_url must be a string."
    cleaned = raw_url.strip()
    if not cleaned:
        return None, None
    if len(cleaned) > 255:
        return None, "video_url must be at most 255 characters."
    parsed = urlparse(cleaned)
    if parsed.scheme.lower() not in ("http", "https") or not parsed.netloc:
        return None, "video_url must be a valid HTTP or HTTPS URL."
    return cleaned, None


def _validate_required_text(value, field_name: str, max_length: int):
    if not isinstance(value, str) or not value.strip():
        return None, f"{field_name} is required."
    cleaned = value.strip()
    if len(cleaned) > max_length:
        return None, f"{field_name} must be at most {max_length} characters."
    return cleaned, None


def _validate_optional_text(value, field_name: str, max_length: int | None = None):
    if value is None:
        return None, None
    if not isinstance(value, str):
        return None, f"{field_name} must be a string."
    cleaned = value.strip()
    if not cleaned:
        return None, None
    if max_length is not None and len(cleaned) > max_length:
        return None, f"{field_name} must be at most {max_length} characters."
    return cleaned, None


@my_exercises_bp.route("", methods=["GET"])
@jwt_required()
def list_my_exercises():
    """Return all custom exercises owned by the authenticated user."""
    user_id = int(get_jwt_identity())
    exercises = (
        CustomExercise.query.filter_by(user_id=user_id)
        .order_by(CustomExercise.created_at.desc(), CustomExercise.id.desc())
        .all()
    )
    return success([exercise.to_dict() for exercise in exercises])


@my_exercises_bp.route("", methods=["POST"])
@jwt_required()
def create_my_exercise():
    """Create a private custom exercise for the authenticated user."""
    user_id = int(get_jwt_identity())
    data, body_err = _get_json_object()
    if body_err:
        return error(body_err, 400)

    name, name_err = _validate_required_text(data.get("name"), "name", 150)
    if name_err:
        return error(name_err, 400)

    muscle_group, muscle_err = _validate_required_text(
        data.get("muscle_group"), "muscle_group", 50
    )
    if muscle_err:
        return error(muscle_err, 400)

    equipment, eq_err = _validate_optional_text(
        data.get("equipment"), "equipment", 100
    )
    if eq_err:
        return error(eq_err, 400)

    instructions, inst_err = _validate_optional_text(
        data.get("instructions"), "instructions"
    )
    if inst_err:
        return error(inst_err, 400)

    description, desc_err = _validate_optional_text(
        data.get("description"), "description"
    )
    if desc_err:
        return error(desc_err, 400)

    video_url, url_err = _validate_optional_url(data.get("video_url"))
    if url_err:
        return error(url_err, 400)

    exercise = CustomExercise(
        user_id=user_id,
        name=name,
        muscle_group=muscle_group.lower(),
        equipment=equipment,
        instructions=instructions,
        description=description,
        video_url=video_url,
    )
    db.session.add(exercise)
    db.session.commit()
    return success(exercise.to_dict(), 201)


@my_exercises_bp.route("/<int:exercise_id>", methods=["GET"])
@jwt_required()
def get_my_exercise(exercise_id: int):
    """Return a single custom exercise owned by the authenticated user."""
    user_id = int(get_jwt_identity())
    exercise = CustomExercise.query.filter_by(
        id=exercise_id, user_id=user_id
    ).first()
    if not exercise:
        return error("Custom exercise not found.", 404)
    return success(exercise.to_dict())


@my_exercises_bp.route("/<int:exercise_id>", methods=["PUT"])
@jwt_required()
def update_my_exercise(exercise_id: int):
    """Update a custom exercise owned by the authenticated user."""
    user_id = int(get_jwt_identity())
    exercise = CustomExercise.query.filter_by(
        id=exercise_id, user_id=user_id
    ).first()
    if not exercise:
        return error("Custom exercise not found.", 404)

    data, body_err = _get_json_object()
    if body_err:
        return error(body_err, 400)

    if "name" in data:
        name, name_err = _validate_required_text(data.get("name"), "name", 150)
        if name_err:
            return error(name_err, 400)
        exercise.name = name

    if "muscle_group" in data:
        muscle_group, muscle_err = _validate_required_text(
            data.get("muscle_group"), "muscle_group", 50
        )
        if muscle_err:
            return error(muscle_err, 400)
        exercise.muscle_group = muscle_group.lower()

    if "equipment" in data:
        equipment, eq_err = _validate_optional_text(
            data.get("equipment"), "equipment", 100
        )
        if eq_err:
            return error(eq_err, 400)
        exercise.equipment = equipment

    if "instructions" in data:
        instructions, inst_err = _validate_optional_text(
            data.get("instructions"), "instructions"
        )
        if inst_err:
            return error(inst_err, 400)
        exercise.instructions = instructions

    if "description" in data:
        description, desc_err = _validate_optional_text(
            data.get("description"), "description"
        )
        if desc_err:
            return error(desc_err, 400)
        exercise.description = description

    if "video_url" in data:
        video_url, url_err = _validate_optional_url(data.get("video_url"))
        if url_err:
            return error(url_err, 400)
        exercise.video_url = video_url

    db.session.commit()
    return success(exercise.to_dict())


@my_exercises_bp.route("/<int:exercise_id>", methods=["DELETE"])
@jwt_required()
def delete_my_exercise(exercise_id: int):
    """Delete a custom exercise owned by the authenticated user."""
    user_id = int(get_jwt_identity())
    exercise = CustomExercise.query.filter_by(
        id=exercise_id, user_id=user_id
    ).first()
    if not exercise:
        return error("Custom exercise not found.", 404)

    in_use = CustomPlanExercise.query.filter_by(
        custom_exercise_id=exercise_id
    ).first()
    if in_use:
        return error(
            "Cannot delete this custom exercise because it is used in a "
            "custom workout plan.",
            409,
        )

    in_history = SetLog.query.filter_by(
        custom_exercise_id=exercise_id
    ).first()
    if in_history:
        return error(
            "Cannot delete this custom exercise because it is referenced by "
            "recorded workout history.",
            409,
        )

    try:
        db.session.delete(exercise)
        db.session.commit()
    except IntegrityError:
        db.session.rollback()
        return error(
            "Cannot delete this custom exercise because it is still referenced.",
            409,
        )
    return success({"deleted": True, "id": exercise_id})
