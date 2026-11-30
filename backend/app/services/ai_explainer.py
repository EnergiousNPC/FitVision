"""
services/ai_explainer.py — LLM explanation stub.

CRITICAL DESIGN CONSTRAINT:
  The LLM EXPLAINS the plan. It CANNOT change exercises, sets, reps,
  or any structured field. The rules engine always has final say.

Current status: STUB — returns a template string.

TODO (students): Replace the stub body with a real Gemini / OpenAI call.
  Suggested integration steps:
    1. Add GEMINI_API_KEY (or OPENAI_API_KEY) to .env and config.py.
    2. Install the appropriate SDK (google-generativeai or openai).
    3. Build a prompt that includes the plan summary (name, goal, sessions).
    4. Call the API and return the text response.
    5. Ensure the prompt explicitly forbids the model from suggesting
       exercise substitutions or overriding safety rules.

Example prompt template (fill in and send to the LLM):
  "You are a fitness coach assistant. Explain the following workout plan
   in 2–3 friendly paragraphs. Do NOT suggest changes to the plan.
   Do NOT make health or medical claims.
   Plan: {plan_summary}"
"""

from typing import Dict, Any


def explain_plan(plan: Dict[str, Any]) -> str:
    """
    Return a plain-English explanation of the generated plan.

    :param plan: Plan dict from workout_engine / validator.
    :returns: Explanation string stored in WorkoutPlan.ai_explanation.
    """
    # TODO: replace this stub with a real LLM call (see module docstring).
    name = plan.get("name", "your plan")
    sessions = plan.get("sessions", [])
    num_sessions = len(sessions)

    stub = (
        f"Your personalised plan '{name}' is designed for {num_sessions} "
        f"training day{'s' if num_sessions != 1 else ''} per week. "
        "Each session targets specific muscle groups to ensure balanced development "
        "and adequate recovery time between sessions. "
        "Follow the prescribed sets and reps, and adjust weight so the last "
        "rep of each set is challenging but achievable with good form. "
        "\n\n"
        "[AI explanation stub — replace with a real LLM call in ai_explainer.py]"
    )
    return stub
