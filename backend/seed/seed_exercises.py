"""
seed/seed_exercises.py — Populate the exercise catalogue and equipment table.

Run from the backend/ directory:
    python -m seed.seed_exercises

This script is idempotent: it checks for existing rows before inserting,
so it's safe to run multiple times.

Exercises span: chest, back, legs, shoulders, arms, core, cardio.
Difficulties: beginner, intermediate, advanced.
Equipment: Bodyweight (null), Barbell, Dumbbell, Resistance Band,
           Pull-up Bar, Bench, Kettlebell, Cable Machine, Treadmill.
"""

import sys
import os

# Allow running from the backend/ directory.
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from app import create_app
from app.extensions import db
from app.models.equipment import Equipment
from app.models.exercise import Exercise

# ── Equipment catalogue ───────────────────────────────────────────────────────
EQUIPMENT_LIST = [
    {"name": "Barbell",        "description": "Straight Olympic or standard barbell."},
    {"name": "Dumbbell",       "description": "Adjustable or fixed-weight dumbbells."},
    {"name": "Resistance Band","description": "Elastic loop or tube resistance band."},
    {"name": "Pull-up Bar",    "description": "Doorframe or wall-mounted pull-up bar."},
    {"name": "Bench",          "description": "Flat or adjustable weight bench."},
    {"name": "Kettlebell",     "description": "Cast-iron or vinyl kettlebell."},
    {"name": "Cable Machine",  "description": "Cable pulley machine found in gyms."},
    {"name": "Treadmill",      "description": "Motorised or manual treadmill."},
]

# ── Exercise catalogue ────────────────────────────────────────────────────────
# equipment=None → bodyweight (no equipment needed)
EXERCISES = [
    # ── CHEST ──
    {
        "name": "Push-Up",
        "muscle_group": "chest",
        "difficulty": "beginner",
        "equipment": None,
        "description": "Classic upper-body push exercise.",
        "instructions": "1. Start in plank position.\n2. Lower chest to floor.\n3. Push back up.",
    },
    {
        "name": "Wide-Grip Push-Up",
        "muscle_group": "chest",
        "difficulty": "beginner",
        "equipment": None,
        "description": "Wider hand placement emphasises outer chest.",
        "instructions": "1. Place hands wider than shoulder-width.\n2. Perform a standard push-up.",
    },
    {
        "name": "Barbell Bench Press",
        "muscle_group": "chest",
        "difficulty": "intermediate",
        "equipment": "Barbell",
        "description": "Compound chest press with a barbell.",
        "instructions": "1. Lie on bench, grip bar slightly wider than shoulders.\n2. Lower to chest.\n3. Press up explosively.",
    },
    {
        "name": "Dumbbell Flye",
        "muscle_group": "chest",
        "difficulty": "intermediate",
        "equipment": "Dumbbell",
        "description": "Isolation exercise for chest stretch and squeeze.",
        "instructions": "1. Lie on bench with dumbbells above chest.\n2. Lower arms in wide arc.\n3. Squeeze chest to return.",
    },
    # ── BACK ──
    {
        "name": "Pull-Up",
        "muscle_group": "back",
        "difficulty": "intermediate",
        "equipment": "Pull-up Bar",
        "description": "Compound back exercise using bodyweight.",
        "instructions": "1. Hang from bar with overhand grip.\n2. Pull chin above bar.\n3. Lower with control.",
    },
    {
        "name": "Inverted Row",
        "muscle_group": "back",
        "difficulty": "beginner",
        "equipment": None,
        "description": "Horizontal pulling exercise using a table or bar at hip height.",
        "instructions": "1. Lie under bar or table edge.\n2. Pull chest up to bar.\n3. Lower with control.",
    },
    {
        "name": "Barbell Bent-Over Row",
        "muscle_group": "back",
        "difficulty": "intermediate",
        "equipment": "Barbell",
        "description": "Heavy compound row for overall back thickness.",
        "instructions": "1. Hip-hinge to 45°.\n2. Pull bar to lower ribcage.\n3. Lower with control.",
    },
    {
        "name": "Dumbbell Single-Arm Row",
        "muscle_group": "back",
        "difficulty": "beginner",
        "equipment": "Dumbbell",
        "description": "Unilateral back exercise for balanced development.",
        "instructions": "1. Place knee on bench.\n2. Pull dumbbell to hip.\n3. Lower with control.",
    },
    {
        "name": "Resistance Band Pull-Apart",
        "muscle_group": "back",
        "difficulty": "beginner",
        "equipment": "Resistance Band",
        "description": "Rear-delt and upper-back activation with a band.",
        "instructions": "1. Hold band at shoulder width.\n2. Pull apart to T position.\n3. Return slowly.",
    },
    # ── LEGS ──
    {
        "name": "Bodyweight Squat",
        "muscle_group": "legs",
        "difficulty": "beginner",
        "equipment": None,
        "description": "Foundational lower-body exercise.",
        "instructions": "1. Feet shoulder-width apart.\n2. Lower until thighs are parallel.\n3. Drive through heels to stand.",
    },
    {
        "name": "Barbell Back Squat",
        "muscle_group": "legs",
        "difficulty": "intermediate",
        "equipment": "Barbell",
        "description": "Primary leg compound with a barbell across the upper back.",
        "instructions": "1. Bar on traps, brace core.\n2. Squat to parallel or below.\n3. Drive through heels.",
    },
    {
        "name": "Dumbbell Lunge",
        "muscle_group": "legs",
        "difficulty": "beginner",
        "equipment": "Dumbbell",
        "description": "Unilateral leg exercise for balance and strength.",
        "instructions": "1. Hold dumbbells at sides.\n2. Step forward, lower back knee near floor.\n3. Push back to start.",
    },
    {
        "name": "Glute Bridge",
        "muscle_group": "legs",
        "difficulty": "beginner",
        "equipment": None,
        "description": "Posterior chain activation targeting glutes and hamstrings.",
        "instructions": "1. Lie on back, feet flat.\n2. Drive hips to ceiling, squeeze glutes.\n3. Lower slowly.",
    },
    {
        "name": "Romanian Deadlift",
        "muscle_group": "legs",
        "difficulty": "intermediate",
        "equipment": "Barbell",
        "description": "Hip-hinge for hamstrings and glutes.",
        "instructions": "1. Hold bar at hip level.\n2. Hinge hips back, lower bar to mid-shin.\n3. Drive hips forward to stand.",
    },
    {
        "name": "Kettlebell Swing",
        "muscle_group": "legs",
        "difficulty": "intermediate",
        "equipment": "Kettlebell",
        "description": "Explosive hip-hinge for power and conditioning.",
        "instructions": "1. Hinge hips, swing bell between legs.\n2. Drive hips forward, swing to shoulder height.\n3. Control on descent.",
    },
    # ── SHOULDERS ──
    {
        "name": "Pike Push-Up",
        "muscle_group": "shoulders",
        "difficulty": "beginner",
        "equipment": None,
        "description": "Overhead pressing pattern using bodyweight.",
        "instructions": "1. Form inverted V with body.\n2. Lower head toward floor.\n3. Press back up.",
    },
    {
        "name": "Dumbbell Overhead Press",
        "muscle_group": "shoulders",
        "difficulty": "beginner",
        "equipment": "Dumbbell",
        "description": "Vertical push for deltoid development.",
        "instructions": "1. Dumbbells at ear level.\n2. Press overhead until arms are straight.\n3. Lower with control.",
    },
    {
        "name": "Barbell Overhead Press",
        "muscle_group": "shoulders",
        "difficulty": "intermediate",
        "equipment": "Barbell",
        "description": "Standing compound press for full deltoid and core engagement.",
        "instructions": "1. Bar at collar-bone level.\n2. Brace core, press overhead.\n3. Lower to start.",
    },
    {
        "name": "Resistance Band Lateral Raise",
        "muscle_group": "shoulders",
        "difficulty": "beginner",
        "equipment": "Resistance Band",
        "description": "Medial deltoid isolation with a band.",
        "instructions": "1. Stand on band, handles at sides.\n2. Raise arms to shoulder height.\n3. Lower slowly.",
    },
    # ── ARMS ──
    {
        "name": "Dumbbell Bicep Curl",
        "muscle_group": "arms",
        "difficulty": "beginner",
        "equipment": "Dumbbell",
        "description": "Classic bicep isolation exercise.",
        "instructions": "1. Stand with dumbbells at sides.\n2. Curl to shoulder height.\n3. Lower with control.",
    },
    {
        "name": "Tricep Dip",
        "muscle_group": "arms",
        "difficulty": "beginner",
        "equipment": None,
        "description": "Bodyweight tricep exercise using a chair or bench edge.",
        "instructions": "1. Hands on edge, legs extended.\n2. Lower until elbows reach 90°.\n3. Press back up.",
    },
    {
        "name": "Resistance Band Tricep Pushdown",
        "muscle_group": "arms",
        "difficulty": "beginner",
        "equipment": "Resistance Band",
        "description": "Tricep isolation using an anchored band.",
        "instructions": "1. Anchor band overhead.\n2. Push handle down until arms straight.\n3. Return slowly.",
    },
    # ── CORE ──
    {
        "name": "Plank",
        "muscle_group": "core",
        "difficulty": "beginner",
        "equipment": None,
        "description": "Isometric core stability exercise.",
        "instructions": "1. Forearms on floor, body in straight line.\n2. Hold position.\n3. Breathe normally.",
    },
    {
        "name": "Dead Bug",
        "muscle_group": "core",
        "difficulty": "beginner",
        "equipment": None,
        "description": "Anti-extension core exercise safe for lower-back issues.",
        "instructions": "1. Lie on back, arms up, knees at 90°.\n2. Lower opposite arm and leg.\n3. Return and repeat other side.",
    },
    {
        "name": "Bicycle Crunch",
        "muscle_group": "core",
        "difficulty": "beginner",
        "equipment": None,
        "description": "Rotational core exercise for obliques and rectus abdominis.",
        "instructions": "1. Hands behind head, knees bent.\n2. Rotate elbow to opposite knee.\n3. Alternate sides.",
    },
    {
        "name": "Hanging Knee Raise",
        "muscle_group": "core",
        "difficulty": "intermediate",
        "equipment": "Pull-up Bar",
        "description": "Lower-core exercise performed hanging from a bar.",
        "instructions": "1. Hang from pull-up bar.\n2. Draw knees to chest.\n3. Lower with control.",
    },
    # ── CARDIO ──
    {
        "name": "Jumping Jacks",
        "muscle_group": "cardio",
        "difficulty": "beginner",
        "equipment": None,
        "description": "Full-body cardiovascular warm-up exercise.",
        "instructions": "1. Stand with feet together, arms at sides.\n2. Jump feet apart and raise arms overhead.\n3. Return to start.",
    },
    {
        "name": "Burpee",
        "muscle_group": "cardio",
        "difficulty": "intermediate",
        "equipment": None,
        "description": "High-intensity full-body conditioning exercise.",
        "instructions": "1. Squat and place hands on floor.\n2. Jump feet back to plank.\n3. Perform push-up.\n4. Jump feet forward.\n5. Jump up with arms overhead.",
    },
    {
        "name": "Mountain Climber",
        "muscle_group": "cardio",
        "difficulty": "beginner",
        "equipment": None,
        "description": "Dynamic core and cardiovascular exercise.",
        "instructions": "1. Start in push-up position.\n2. Drive alternating knees toward chest.\n3. Maintain hip level.",
    },
    {
        "name": "Treadmill Walk / Jog",
        "muscle_group": "cardio",
        "difficulty": "beginner",
        "equipment": "Treadmill",
        "description": "Low-impact cardiovascular exercise on a treadmill.",
        "instructions": "1. Set speed 4–8 km/h for walk, 8–12 km/h for jog.\n2. Maintain upright posture.\n3. Swing arms naturally.",
    },
]


def seed():
    """Insert equipment and exercises if they don't already exist."""
    app = create_app()
    with app.app_context():
        # ── Equipment ─────────────────────────────────────────────────────
        eq_map = {}  # name → Equipment instance
        for eq_data in EQUIPMENT_LIST:
            existing = Equipment.query.filter_by(name=eq_data["name"]).first()
            if existing:
                eq_map[eq_data["name"]] = existing
            else:
                eq = Equipment(**eq_data)
                db.session.add(eq)
                db.session.flush()
                eq_map[eq_data["name"]] = eq
                print(f"  [+] Equipment: {eq_data['name']}")

        db.session.commit()

        # ── Exercises ─────────────────────────────────────────────────────
        for ex_data in EXERCISES:
            if Exercise.query.filter_by(name=ex_data["name"]).first():
                continue  # already seeded

            eq_name = ex_data.pop("equipment")
            eq_instance = eq_map.get(eq_name) if eq_name else None
            exercise = Exercise(
                equipment_id=eq_instance.id if eq_instance else None,
                **ex_data,
            )
            db.session.add(exercise)
            print(f"  [+] Exercise: {exercise.name}")

        db.session.commit()
        print("\nSeed complete.")


if __name__ == "__main__":
    seed()
