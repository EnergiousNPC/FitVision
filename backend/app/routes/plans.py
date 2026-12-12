"""
routes/plans.py — Workout plan endpoints.

POST /api/plans/generate   — generate a plan using the rules engine
GET  /api/plans            — list the user's plans
GET  /api/plans/<id>       — get one plan with sessions and exercises
DELETE /api/plans/<id>     — delete a plan

The engine (services/workout_engine.py) builds the plan structure.
The validator (services/validator.py) checks safety rules.
The plan explainer (services/plan_explainer.py) describes the generated plan.
"""

from flask import Blueprint, request
from flask_jwt_extended import jwt_required, get_jwt_identity
from ..extensions import db
from ..models.workout_plan import WorkoutPlan
from ..models.fitness_profile import FitnessProfile
from ..models.equipment import UserEquipment
from ..services.workout_engine import generate_plan
from ..services.validator import validate_plan
from ..services.plan_explainer import explain_plan
from ..utils.responses import success, error

plans_bp = Blueprint("plans", __name__)


@plans_bp.route("/generate", methods=["POST"])
@jwt_required()
def generate():
    """
    Generate a personalised workout plan using the rules-based engine.

    The engine reads the user's profile (goal, experience, days/week, session duration)
    and available equipment, then selects exercises and builds sessions.
    The validator checks volume limits, rest days, and equipment availability.
    The plan explainer adds a plain-English description using the plan data.

    Returns the full plan with nested sessions and exercises.
    """
    user_id = int(get_jwt_identity())

    # ── Load user profile ─────────────────────────────────────────────────
    profile = FitnessProfile.query.filter_by(user_id=user_id).first()
    if not profile or not profile.goal or not profile.experience_level:
        return error(
            "Complete your profile (goal, experience level, days per week) "
            "before generating a plan.",
            400,
        )

    # ── Load user equipment (None means bodyweight-only) ──────────────────
    eq_rows = UserEquipment.query.filter_by(user_id=user_id).all()
    equipment_ids = [row.equipment_id for row in eq_rows]

    # ── Engine → Validator → Explainer ────────────────────────────────────
    try:
        plan_data = generate_plan(
            goal=profile.goal,
            experience=profile.experience_level,
            days_per_week=profile.days_per_week or 3,
            equipment_ids=equipment_ids,
            session_duration_minutes=profile.session_duration_minutes or 45,
        )
        plan_data = validate_plan(plan_data, equipment_ids=equipment_ids)
        explanation = explain_plan(plan_data)
    except ValueError as exc:
        return error(str(exc), 422)

    # ── Persist plan ──────────────────────────────────────────────────────
    plan = WorkoutPlan(
        user_id=user_id,
        name=plan_data["name"],
        goal=profile.goal,
        experience_level=profile.experience_level,
        days_per_week=profile.days_per_week,
        ai_explanation=explanation,
    )
    db.session.add(plan)
    db.session.flush()

    from ..models.workout_plan import PlanSession, PlanExercise

    for session_data in plan_data.get("sessions", []):
        session = PlanSession(
            plan_id=plan.id,
            day_number=session_data["day_number"],
            focus=session_data.get("focus"),
        )
        db.session.add(session)
        db.session.flush()

        for i, ex_data in enumerate(session_data.get("exercises", []), start=1):
            pe = PlanExercise(
                session_id=session.id,
                exercise_id=ex_data["exercise_id"],
                order=i,
                sets=ex_data.get("sets", 3),
                reps=ex_data.get("reps"),
                duration_seconds=ex_data.get("duration_seconds"),
                rest_seconds=ex_data.get("rest_seconds", 60),
                notes=ex_data.get("notes"),
            )
            db.session.add(pe)

    db.session.commit()

    # Refresh to load relationships before serialising.
    db.session.refresh(plan)
    return success(plan.to_dict(include_sessions=True), 201)


@plans_bp.route("", methods=["GET"])
@jwt_required()
def list_plans():
    """List all workout plans belonging to the current user (newest first)."""
    user_id = int(get_jwt_identity())
    plans = (
        WorkoutPlan.query
        .filter_by(user_id=user_id)
        .order_by(WorkoutPlan.created_at.desc())
        .all()
    )
    return success([p.to_dict() for p in plans])


@plans_bp.route("/<int:plan_id>", methods=["GET"])
@jwt_required()
def get_plan(plan_id: int):
    """Return a single plan with all sessions and exercises."""
    user_id = int(get_jwt_identity())
    plan = WorkoutPlan.query.filter_by(id=plan_id, user_id=user_id).first()
    if not plan:
        return error("Plan not found.", 404)
    return success(plan.to_dict(include_sessions=True))


@plans_bp.route("/<int:plan_id>", methods=["DELETE"])
@jwt_required()
def delete_plan(plan_id: int):
    """Delete a plan (and cascade-delete its sessions/exercises)."""
    user_id = int(get_jwt_identity())
    plan = WorkoutPlan.query.filter_by(id=plan_id, user_id=user_id).first()
    if not plan:
        return error("Plan not found.", 404)
    db.session.delete(plan)
    db.session.commit()
    return success({"message": "Plan deleted."})
