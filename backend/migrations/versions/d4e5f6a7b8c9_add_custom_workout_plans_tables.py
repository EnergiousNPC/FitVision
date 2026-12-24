"""Add custom workout plans tables

Revision ID: d4e5f6a7b8c9
Revises: c3d4e5f6a7b8
Create Date: 2026-12-24 13:45:00.000000

"""
from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision = "d4e5f6a7b8c9"
down_revision = "c3d4e5f6a7b8"
branch_labels = None
depends_on = None


def upgrade():
    op.create_table(
        "custom_workout_plans",
        sa.Column("id", sa.Integer(), nullable=False),
        sa.Column("user_id", sa.Integer(), nullable=False),
        sa.Column("title", sa.String(length=150), nullable=False),
        sa.Column("created_at", sa.DateTime(), nullable=False),
        sa.Column("updated_at", sa.DateTime(), nullable=False),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    with op.batch_alter_table("custom_workout_plans", schema=None) as batch_op:
        batch_op.create_index(
            batch_op.f("ix_custom_workout_plans_user_id"),
            ["user_id"],
            unique=False,
        )

    op.create_table(
        "custom_plan_days",
        sa.Column("id", sa.Integer(), nullable=False),
        sa.Column("plan_id", sa.Integer(), nullable=False),
        sa.Column("day_number", sa.Integer(), nullable=False),
        sa.Column("focus", sa.String(length=100), nullable=True),
        sa.Column("created_at", sa.DateTime(), nullable=False),
        sa.Column("updated_at", sa.DateTime(), nullable=False),
        sa.ForeignKeyConstraint(
            ["plan_id"], ["custom_workout_plans.id"], ondelete="CASCADE"
        ),
        sa.PrimaryKeyConstraint("id"),
    )
    with op.batch_alter_table("custom_plan_days", schema=None) as batch_op:
        batch_op.create_index(
            batch_op.f("ix_custom_plan_days_plan_id"),
            ["plan_id"],
            unique=False,
        )

    op.create_table(
        "custom_plan_exercises",
        sa.Column("id", sa.Integer(), nullable=False),
        sa.Column("day_id", sa.Integer(), nullable=False),
        sa.Column("public_exercise_id", sa.Integer(), nullable=True),
        sa.Column("custom_exercise_id", sa.Integer(), nullable=True),
        sa.Column("exercise_order", sa.Integer(), nullable=False),
        sa.Column("sets", sa.Integer(), nullable=False),
        sa.Column("reps", sa.Integer(), nullable=False),
        sa.Column("rest_seconds", sa.Integer(), nullable=False),
        sa.CheckConstraint(
            "(public_exercise_id IS NOT NULL AND custom_exercise_id IS NULL) OR "
            "(public_exercise_id IS NULL AND custom_exercise_id IS NOT NULL)",
            name="ck_custom_plan_exercises_single_source",
        ),
        sa.ForeignKeyConstraint(
            ["custom_exercise_id"], ["custom_exercises.id"], ondelete="RESTRICT"
        ),
        sa.ForeignKeyConstraint(
            ["day_id"], ["custom_plan_days.id"], ondelete="CASCADE"
        ),
        sa.ForeignKeyConstraint(
            ["public_exercise_id"], ["exercises.id"], ondelete="RESTRICT"
        ),
        sa.PrimaryKeyConstraint("id"),
    )
    with op.batch_alter_table("custom_plan_exercises", schema=None) as batch_op:
        batch_op.create_index(
            batch_op.f("ix_custom_plan_exercises_day_id"),
            ["day_id"],
            unique=False,
        )


def downgrade():
    with op.batch_alter_table("custom_plan_exercises", schema=None) as batch_op:
        batch_op.drop_index(batch_op.f("ix_custom_plan_exercises_day_id"))
    op.drop_table("custom_plan_exercises")

    with op.batch_alter_table("custom_plan_days", schema=None) as batch_op:
        batch_op.drop_index(batch_op.f("ix_custom_plan_days_plan_id"))
    op.drop_table("custom_plan_days")

    with op.batch_alter_table("custom_workout_plans", schema=None) as batch_op:
        batch_op.drop_index(batch_op.f("ix_custom_workout_plans_user_id"))
    op.drop_table("custom_workout_plans")
