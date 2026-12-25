"""
routes/logs.py — Workout logging endpoints.

POST /api/logs        — record a completed workout session
GET  /api/logs        — list the user's workout logs (newest first)
GET  /api/logs/<id>   — get one log with all set data
"""

from flask import Blueprint, request
from flask_jwt_extended import jwt_required, get_jwt_identity
from sqlalchemy.orm import joinedload, selectinload

from ..extensions import db
from ..models.custom_exercise import CustomExercise
from ..models.custom_workout_plan import CustomPlanDay, CustomWorkoutPlan
from ..models.workout_log import SetLog, WorkoutLog
from ..models.workout_plan import PlanSession, WorkoutPlan
from ..models.exercise import Exercise
from ..utils.responses import success, error

logs_bp = Blueprint("logs", __name__)


@logs_bp.route("", methods=["POST"])
@jwt_required()
def create_log():
    """
    Record a completed workout session.

    Expected JSON body:
    {
      "plan_session_id": <int|null>,
      "duration_minutes": <int|null>,
      "notes": <str|null>,
      "sets": [
        {
          "exercise_id": <int>,
          "set_number": <int>,
          "reps_completed": <int|null>,
          "weight_kg": <float|null>,
          "duration_seconds": <int|null>,
          "rpe": <int 1-10|null>
        },
        ...
      ]
    }
    """
    user_id = int(get_jwt_identity())
    data = request.get_json(silent=True) or {}

    sets_data = data.get("sets", [])
    if not isinstance(sets_data, list):
        return error("'sets' must be a list.", 400)

    plan_session_id = data.get("plan_session_id")
    custom_plan_day_id = data.get("custom_plan_day_id")
    if plan_session_id is not None and custom_plan_day_id is not None:
        return error(
            "Specify at most one of plan_session_id or custom_plan_day_id.",
            400,
        )
    if plan_session_id is not None:
        if not isinstance(plan_session_id, int) or isinstance(plan_session_id, bool):
            return error("plan_session_id must be an integer.", 400)
        session = (
            PlanSession.query
            .join(WorkoutPlan)
            .filter(
                PlanSession.id == plan_session_id,
                WorkoutPlan.user_id == user_id,
            )
            .first()
        )
        if not session:
            return error(f"Plan session id={plan_session_id} not found.", 404)
    if custom_plan_day_id is not None:
        if not isinstance(custom_plan_day_id, int) or isinstance(custom_plan_day_id, bool):
            return error("custom_plan_day_id must be an integer.", 400)
        day = (
            CustomPlanDay.query
            .join(CustomWorkoutPlan)
            .filter(
                CustomPlanDay.id == custom_plan_day_id,
                CustomWorkoutPlan.user_id == user_id,
            )
            .first()
        )
        if not day:
            return error(f"Custom plan day id={custom_plan_day_id} not found.", 404)

    # Validate each set entry.
    for s in sets_data:
        if not isinstance(s, dict):
            return error("Each set entry must be a JSON object.", 400)
        ex_id = s.get("exercise_id")
        custom_ex_id = s.get("custom_exercise_id")
        has_public = ex_id is not None
        has_custom = custom_ex_id is not None
        if has_public == has_custom:
            return error(
                "Each set must specify exactly one of exercise_id or custom_exercise_id.",
                400,
            )
        if has_public:
            ex = db.session.get(Exercise, ex_id)
            if not ex:
                return error(f"Exercise id={ex_id} not found.", 404)
        else:
            custom_ex = CustomExercise.query.filter_by(
                id=custom_ex_id, user_id=user_id
            ).first()
            if not custom_ex:
                return error(f"Custom exercise id={custom_ex_id} not found.", 404)
        if s.get("rpe") is not None and not (1 <= int(s["rpe"]) <= 10):
            return error("rpe must be between 1 and 10.", 400)

    log = WorkoutLog(
        user_id=user_id,
        plan_session_id=data.get("plan_session_id"),
        custom_plan_day_id=custom_plan_day_id,
        duration_minutes=data.get("duration_minutes"),
        notes=data.get("notes"),
    )
    db.session.add(log)
    db.session.flush()

    for s in sets_data:
        ex_id = s.get("exercise_id")
        custom_ex_id = s.get("custom_exercise_id")
        db.session.add(SetLog(
            log_id=log.id,
            exercise_id=int(ex_id) if ex_id is not None else None,
            custom_exercise_id=int(custom_ex_id) if custom_ex_id is not None else None,
            set_number=int(s.get("set_number", 1)),
            reps_completed=s.get("reps_completed"),
            weight_kg=s.get("weight_kg"),
            duration_seconds=s.get("duration_seconds"),
            rpe=s.get("rpe"),
        ))

    db.session.commit()
    db.session.refresh(log)
    return success(log.to_dict(), 201)


@logs_bp.route("", methods=["GET"])
@jwt_required()
def list_logs():
    """Return all of the user's workout logs, newest first."""
    user_id = int(get_jwt_identity())
    include_sets = request.args.get("include_sets", "").strip().lower() in {
        "1",
        "true",
        "yes",
    }
    query = (
        WorkoutLog.query
        .options(
            joinedload(WorkoutLog.plan_session).joinedload(PlanSession.plan),
            joinedload(WorkoutLog.custom_plan_day).joinedload(CustomPlanDay.plan),
        )
        .filter_by(user_id=user_id)
        .order_by(WorkoutLog.logged_at.desc())
    )
    if include_sets:
        query = query.options(
            selectinload(WorkoutLog.set_logs).joinedload(SetLog.exercise),
            selectinload(WorkoutLog.set_logs).joinedload(SetLog.custom_exercise),
        )
    logs = query.all()
    return success([log.to_dict(include_sets=include_sets) for log in logs])


@logs_bp.route("/<int:log_id>", methods=["GET"])
@jwt_required()
def get_log(log_id: int):
    """Return one workout log with its full set data."""
    user_id = int(get_jwt_identity())
    log = (
        WorkoutLog.query
        .options(
            joinedload(WorkoutLog.plan_session).joinedload(PlanSession.plan),
            joinedload(WorkoutLog.custom_plan_day).joinedload(CustomPlanDay.plan),
            selectinload(WorkoutLog.set_logs).joinedload(SetLog.exercise),
            selectinload(WorkoutLog.set_logs).joinedload(SetLog.custom_exercise),
        )
        .filter_by(id=log_id, user_id=user_id)
        .first()
    )
    if not log:
        return error("Log not found.", 404)
    return success(log.to_dict(include_sets=True))
