from app.services.plan_explainer import explain_plan


def test_explain_plan_summarizes_sessions_and_exercises():
    plan = {
        "name": "Beginner General Fitness Plan",
        "sessions": [
            {
                "focus": "Full Body",
                "exercises": [{"exercise_id": 1}, {"exercise_id": 2}],
            },
            {"focus": "Lower Body", "exercises": [{"exercise_id": 3}]},
        ],
    }

    explanation = explain_plan(plan)

    assert "2 training days per week" in explanation
    assert "3 exercises" in explanation
    assert "Full Body, Lower Body" in explanation
    assert "good form" in explanation
    assert "stub" not in explanation.lower()
