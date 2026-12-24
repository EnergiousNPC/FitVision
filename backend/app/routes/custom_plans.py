"""
routes/custom_plans.py — User-created custom workout plan endpoints.

GET    /api/custom-plans       — list logged-in user's custom plans
POST   /api/custom-plans       — create a custom plan
GET    /api/custom-plans/<id>  — get an owned custom plan with days & exercises
PUT    /api/custom-plans/<id>  — replace/update an owned custom plan
DELETE /api/custom-plans/<id>  — delete an owned custom plan
"""

from flask import Blueprint, request
from flask_jwt_extended import get_jwt_identity, jwt_required
from sqlalchemy.orm import selectinload

from ..extensions import db
from ..models.custom_exercise import CustomExercise
from ..models.custom_workout_plan import (
    CUSTOM_PLAN_DEFAULT_REPS,
    CUSTOM_PLAN_DEFAULT_REST_SECONDS,
    CUSTOM_PLAN_DEFAULT_SETS,
    CUSTOM_PLAN_MAX_DAYS,
    CustomPlanDay,
    CustomPlanExercise,
    CustomWorkoutPlan,
)
from ..models.exercise import Exercise
from ..utils.responses import error, success

custom_plans_bp = Blueprint("custom_plans", __name__)


def _get_json_object():
    data = request.get_json(silent=True)
    if data is None:
        return {}, None
    if not isinstance(data, dict):
        return None, "Request body must be a JSON object."
    return data, None


def _parse_int(value, field_name: str, minimum: int, default: int | None = None):
    if value is None and default is not None:
        return default, None
    if isinstance(value, bool) or not isinstance(value, int):
        return None, f"{field_name} must be an integer."
    if value < minimum:
        return None, f"{field_name} must be at least {minimum}."
    return value, None


def _validate_and_normalize_plan(data: dict, user_id: int):
    raw_title = data.get("title")
    if not isinstance(raw_title, str) or not raw_title.strip():
        return None, "title is required."
    title = raw_title.strip()
    if len(title) > 150:
        return None, "title must be at most 150 characters."

    raw_days = data.get("days")
    if not isinstance(raw_days, list) or len(raw_days) == 0:
        return None, "days must be a non-empty list."
    if len(raw_days) > CUSTOM_PLAN_MAX_DAYS:
        return None, f"A custom plan can have at most {CUSTOM_PLAN_MAX_DAYS} days."

    public_ids: set[int] = set()
    custom_ids: set[int] = set()
    normalized_days = []

    for day_idx, raw_day in enumerate(raw_days, start=1):
        if not isinstance(raw_day, dict):
            return None, f"Day {day_idx} must be an object."

        raw_focus = raw_day.get("focus")
        focus = None
        if raw_focus is not None:
            if not isinstance(raw_focus, str):
                return None, f"Day {day_idx} focus must be a string."
            cleaned_focus = raw_focus.strip()
            if len(cleaned_focus) > 100:
                return None, f"Day {day_idx} focus must be at most 100 characters."
            focus = cleaned_focus or None

        raw_exercises = raw_day.get("exercises")
        if not isinstance(raw_exercises, list) or len(raw_exercises) == 0:
            return None, f"Day {day_idx} must contain at least one exercise."

        normalized_exercises = []
        for ex_idx, raw_ex in enumerate(raw_exercises, start=1):
            if not isinstance(raw_ex, dict):
                return None, f"Day {day_idx} exercise {ex_idx} must be an object."

            source = raw_ex.get("source")
            if source not in ("public", "custom"):
                return None, (
                    f"Day {day_idx} exercise {ex_idx} source must be "
                    "'public' or 'custom'."
                )

            exercise_id, id_err = _parse_int(
                raw_ex.get("exercise_id"),
                f"Day {day_idx} exercise {ex_idx} exercise_id",
                minimum=1,
            )
            if id_err:
                return None, id_err

            sets, sets_err = _parse_int(
                raw_ex.get("sets"),
                f"Day {day_idx} exercise {ex_idx} sets",
                minimum=1,
                default=CUSTOM_PLAN_DEFAULT_SETS,
            )
            if sets_err:
                return None, sets_err

            reps, reps_err = _parse_int(
                raw_ex.get("reps"),
                f"Day {day_idx} exercise {ex_idx} reps",
                minimum=1,
                default=CUSTOM_PLAN_DEFAULT_REPS,
            )
            if reps_err:
                return None, reps_err

            rest_seconds, rest_err = _parse_int(
                raw_ex.get("rest_seconds"),
                f"Day {day_idx} exercise {ex_idx} rest_seconds",
                minimum=0,
                default=CUSTOM_PLAN_DEFAULT_REST_SECONDS,
            )
            if rest_err:
                return None, rest_err

            if source == "public":
                public_ids.add(exercise_id)
            else:
                custom_ids.add(exercise_id)

            normalized_exercises.append(
                {
                    "source": source,
                    "exercise_id": exercise_id,
                    "exercise_order": ex_idx,
                    "sets": sets,
                    "reps": reps,
                    "rest_seconds": rest_seconds,
                }
            )

        normalized_days.append(
            {
                "day_number": day_idx,
                "focus": focus,
                "exercises": normalized_exercises,
            }
        )

    if public_ids:
        existing_public = {
            row[0]
            for row in db.session.query(Exercise.id)
            .filter(Exercise.id.in_(public_ids))
            .all()
        }
        missing_public = public_ids - existing_public
        if missing_public:
            return None, "One or more public exercises were not found."

    if custom_ids:
        owned_custom = {
            row[0]
            for row in db.session.query(CustomExercise.id)
            .filter(
                CustomExercise.id.in_(custom_ids),
                CustomExercise.user_id == user_id,
            )
            .all()
        }
        missing_custom = custom_ids - owned_custom
        if missing_custom:
            return None, "One or more custom exercises were not found."

    return {"title": title, "days": normalized_days}, None


def _build_plan_days(plan: CustomWorkoutPlan, days_data: list[dict]):
    for day_data in days_data:
        day = CustomPlanDay(
            plan=plan,
            day_number=day_data["day_number"],
            focus=day_data["focus"],
        )
        db.session.add(day)
        for ex_data in day_data["exercises"]:
            is_public = ex_data["source"] == "public"
            plan_ex = CustomPlanExercise(
                day=day,
                public_exercise_id=ex_data["exercise_id"] if is_public else None,
                custom_exercise_id=None if is_public else ex_data["exercise_id"],
                exercise_order=ex_data["exercise_order"],
                sets=ex_data["sets"],
                reps=ex_data["reps"],
                rest_seconds=ex_data["rest_seconds"],
            )
            db.session.add(plan_ex)


@custom_plans_bp.route("/config", methods=["GET"])
@jwt_required()
def get_custom_plan_config():
    """Return centralized custom-plan limits and default exercise settings."""
    return success(
        {
            "max_days": CUSTOM_PLAN_MAX_DAYS,
            "default_sets": CUSTOM_PLAN_DEFAULT_SETS,
            "default_reps": CUSTOM_PLAN_DEFAULT_REPS,
            "default_rest_seconds": CUSTOM_PLAN_DEFAULT_REST_SECONDS,
        }
    )


@custom_plans_bp.route("", methods=["GET"])
@jwt_required()
def list_custom_plans():
    """Return summary list of custom plans owned by the authenticated user."""
    user_id = int(get_jwt_identity())
    plans = (
        CustomWorkoutPlan.query.options(selectinload(CustomWorkoutPlan.days))
        .filter_by(user_id=user_id)
        .order_by(CustomWorkoutPlan.updated_at.desc(), CustomWorkoutPlan.id.desc())
        .all()
    )
    return success([plan.to_summary_dict() for plan in plans])


@custom_plans_bp.route("", methods=["POST"])
@jwt_required()
def create_custom_plan():
    """Create a custom workout plan for the authenticated user."""
    user_id = int(get_jwt_identity())
    data, body_err = _get_json_object()
    if body_err:
        return error(body_err, 400)

    normalized, val_err = _validate_and_normalize_plan(data, user_id)
    if val_err:
        return error(val_err, 400)

    try:
        plan = CustomWorkoutPlan(user_id=user_id, title=normalized["title"])
        db.session.add(plan)
        _build_plan_days(plan, normalized["days"])
        db.session.commit()
    except Exception:
        db.session.rollback()
        return error("Failed to save custom workout plan.", 500)

    return success(plan.to_dict(), 201)


@custom_plans_bp.route("/<int:plan_id>", methods=["GET"])
@jwt_required()
def get_custom_plan(plan_id: int):
    """Return a single custom plan owned by the authenticated user."""
    user_id = int(get_jwt_identity())
    plan = (
        CustomWorkoutPlan.query.options(
            selectinload(CustomWorkoutPlan.days)
            .selectinload(CustomPlanDay.exercises)
            .selectinload(CustomPlanExercise.public_exercise),
            selectinload(CustomWorkoutPlan.days)
            .selectinload(CustomPlanDay.exercises)
            .selectinload(CustomPlanExercise.custom_exercise),
        )
        .filter_by(id=plan_id, user_id=user_id)
        .first()
    )
    if not plan:
        return error("Custom workout plan not found.", 404)
    return success(plan.to_dict())


@custom_plans_bp.route("/<int:plan_id>", methods=["PUT"])
@jwt_required()
def update_custom_plan(plan_id: int):
    """Atomically replace title, days, and exercises of an owned custom plan."""
    user_id = int(get_jwt_identity())
    plan = CustomWorkoutPlan.query.filter_by(id=plan_id, user_id=user_id).first()
    if not plan:
        return error("Custom workout plan not found.", 404)

    data, body_err = _get_json_object()
    if body_err:
        return error(body_err, 400)

    normalized, val_err = _validate_and_normalize_plan(data, user_id)
    if val_err:
        return error(val_err, 400)

    try:
        plan.title = normalized["title"]
        plan.days.clear()
        db.session.flush()
        _build_plan_days(plan, normalized["days"])
        db.session.commit()
    except Exception:
        db.session.rollback()
        return error("Failed to update custom workout plan.", 500)

    return success(plan.to_dict())


@custom_plans_bp.route("/<int:plan_id>", methods=["DELETE"])
@jwt_required()
def delete_custom_plan(plan_id: int):
    """Delete a custom workout plan owned by the authenticated user."""
    user_id = int(get_jwt_identity())
    plan = CustomWorkoutPlan.query.filter_by(id=plan_id, user_id=user_id).first()
    if not plan:
        return error("Custom workout plan not found.", 404)

    db.session.delete(plan)
    db.session.commit()
    return success({"deleted": True, "id": plan_id})
