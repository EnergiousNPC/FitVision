"""
models/__init__.py — imports all models so Flask-Migrate can detect them.

When Flask-Migrate runs 'flask db migrate', it inspects the metadata of
the db object. Models must be imported (directly or transitively) before
that scan happens. Importing them here guarantees they are always loaded.
"""

from .user import User                          # noqa: F401
from .fitness_profile import FitnessProfile     # noqa: F401
from .equipment import Equipment, UserEquipment # noqa: F401
from .exercise import Exercise                  # noqa: F401
from .custom_exercise import CustomExercise     # noqa: F401
from .custom_workout_plan import (              # noqa: F401
    CustomPlanDay,
    CustomPlanExercise,
    CustomWorkoutPlan,
)
from .workout_plan import WorkoutPlan, PlanSession, PlanExercise  # noqa: F401
from .workout_log import WorkoutLog, SetLog     # noqa: F401
from .body_weight_log import BodyWeightLog      # noqa: F401
from .photo_assessment import PhotoAssessment   # noqa: F401
from .user_feedback import UserFeedback         # noqa: F401
