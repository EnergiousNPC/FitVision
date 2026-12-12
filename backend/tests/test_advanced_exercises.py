import re

from app.models.equipment import Equipment
from app.models.exercise import Exercise
from app.services.workout_engine import generate_plan
from seed import seed_exercises


ADVANCED_MUSCLE_GROUPS = {
    "chest",
    "back",
    "legs",
    "shoulders",
    "arms",
    "core",
}


def _run_seed(app, monkeypatch):
    monkeypatch.setattr(seed_exercises, "create_app", lambda: app)
    seed_exercises.seed()


def test_advanced_catalogue_covers_muscle_groups_and_valid_equipment(
    app, db, monkeypatch
):
    _run_seed(app, monkeypatch)

    with app.app_context():
        advanced = (
            db.session.query(Exercise).filter_by(difficulty="advanced").all()
        )
        groups = {exercise.muscle_group for exercise in advanced}
        equipment_names = {item["name"] for item in seed_exercises.EQUIPMENT_LIST}

        assert ADVANCED_MUSCLE_GROUPS <= groups
        assert "cardio" in groups
        assert all(exercise.description for exercise in advanced)
        assert all(exercise.instructions for exercise in advanced)
        assert all(
            re.match(r"^\d+\.", step.strip())
            for exercise in advanced
            for step in exercise.instructions.splitlines()
        )
        assert all(
            exercise.equipment_required is None
            or exercise.equipment_required.name in equipment_names
            for exercise in advanced
        )


def test_advanced_no_equipment_plans_have_exercises_for_all_day_splits(
    app, db, monkeypatch
):
    _run_seed(app, monkeypatch)

    with app.app_context():
        assert db.session.query(Exercise).filter_by(difficulty="advanced").count()
        for days_per_week in range(1, 8):
            plan = generate_plan(
                goal="build_muscle",
                experience="advanced",
                days_per_week=days_per_week,
                equipment_ids=[],
            )

            assert len(plan["sessions"]) == days_per_week
            assert all(session["exercises"] for session in plan["sessions"])


def test_seed_is_idempotent_and_preserves_existing_records(app, db, monkeypatch):
    with app.app_context():
        existing_equipment = Equipment(
            name="Barbell",
            description="Keep the existing equipment description.",
        )
        existing_exercise = Exercise(
            name="Push-Up",
            muscle_group="chest",
            difficulty="beginner",
            equipment_id=None,
            description="Keep the existing exercise description.",
            instructions="Keep the existing exercise instructions.",
        )
        db.session.add_all([existing_equipment, existing_exercise])
        db.session.commit()

    _run_seed(app, monkeypatch)
    first_counts = (
        db.session.query(Equipment).count(),
        db.session.query(Exercise).count(),
    )
    _run_seed(app, monkeypatch)

    with app.app_context():
        assert (
            db.session.query(Equipment).count(),
            db.session.query(Exercise).count(),
        ) == first_counts
        assert db.session.query(Equipment).filter_by(name="Barbell").one().description == (
            "Keep the existing equipment description."
        )
        assert db.session.query(Exercise).filter_by(name="Push-Up").one().description == (
            "Keep the existing exercise description."
        )
        assert db.session.query(Exercise).filter_by(name="Push-Up").one().instructions == (
            "Keep the existing exercise instructions."
        )
        assert all("equipment" in item for item in seed_exercises.EXERCISES)
