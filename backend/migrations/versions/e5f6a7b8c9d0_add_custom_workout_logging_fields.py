"""Add custom_plan_day_id to workout_logs and custom_exercise_id to set_logs.

Revision ID: e5f6a7b8c9d0
Revises: d4e5f6a7b8c9
Create Date: 2026-12-25 11:45:00.000000
"""

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision = "e5f6a7b8c9d0"
down_revision = "d4e5f6a7b8c9"
branch_labels = None
depends_on = None


def upgrade():
    with op.batch_alter_table("workout_logs", schema=None) as batch_op:
        batch_op.add_column(
            sa.Column("custom_plan_day_id", sa.Integer(), nullable=True)
        )
        batch_op.create_index(
            "ix_workout_logs_custom_plan_day_id",
            ["custom_plan_day_id"],
            unique=False,
        )
        batch_op.create_foreign_key(
            "fk_workout_logs_custom_plan_day_id",
            "custom_plan_days",
            ["custom_plan_day_id"],
            ["id"],
            ondelete="SET NULL",
        )
        batch_op.create_check_constraint(
            "ck_workout_logs_single_plan_source",
            "NOT (plan_session_id IS NOT NULL AND custom_plan_day_id IS NOT NULL)",
        )

    with op.batch_alter_table("set_logs", schema=None) as batch_op:
        batch_op.alter_column(
            "exercise_id",
            existing_type=sa.Integer(),
            nullable=True,
        )
        batch_op.add_column(
            sa.Column("custom_exercise_id", sa.Integer(), nullable=True)
        )
        batch_op.create_index(
            "ix_set_logs_custom_exercise_id",
            ["custom_exercise_id"],
            unique=False,
        )
        batch_op.create_foreign_key(
            "fk_set_logs_custom_exercise_id",
            "custom_exercises",
            ["custom_exercise_id"],
            ["id"],
            ondelete="RESTRICT",
        )
        batch_op.create_check_constraint(
            "ck_set_logs_single_exercise_source",
            "(exercise_id IS NOT NULL AND custom_exercise_id IS NULL) OR "
            "(exercise_id IS NULL AND custom_exercise_id IS NOT NULL)",
        )


def downgrade():
    with op.batch_alter_table("set_logs", schema=None) as batch_op:
        batch_op.drop_constraint(
            "ck_set_logs_single_exercise_source", type_="check"
        )
        batch_op.drop_constraint(
            "fk_set_logs_custom_exercise_id", type_="foreignkey"
        )
        batch_op.drop_index("ix_set_logs_custom_exercise_id")
        batch_op.drop_column("custom_exercise_id")
        batch_op.alter_column(
            "exercise_id",
            existing_type=sa.Integer(),
            nullable=False,
        )

    with op.batch_alter_table("workout_logs", schema=None) as batch_op:
        batch_op.drop_constraint(
            "ck_workout_logs_single_plan_source", type_="check"
        )
        batch_op.drop_constraint(
            "fk_workout_logs_custom_plan_day_id", type_="foreignkey"
        )
        batch_op.drop_index("ix_workout_logs_custom_plan_day_id")
        batch_op.drop_column("custom_plan_day_id")
