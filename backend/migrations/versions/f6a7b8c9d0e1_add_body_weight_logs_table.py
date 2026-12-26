"""Add body_weight_logs table.

Revision ID: f6a7b8c9d0e1
Revises: e5f6a7b8c9d0
Create Date: 2026-12-25 15:40:00.000000
"""

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision = "f6a7b8c9d0e1"
down_revision = "e5f6a7b8c9d0"
branch_labels = None
depends_on = None


def upgrade():
    op.create_table(
        "body_weight_logs",
        sa.Column("id", sa.Integer(), nullable=False),
        sa.Column("user_id", sa.Integer(), nullable=False),
        sa.Column("weight_kg", sa.Numeric(precision=5, scale=2), nullable=False),
        sa.Column("recorded_date", sa.Date(), nullable=False),
        sa.Column("note", sa.Text(), nullable=True),
        sa.Column("created_at", sa.DateTime(), nullable=False),
        sa.Column("updated_at", sa.DateTime(), nullable=False),
        # Literal bounds (20..500) are intentionally retained so this historical
        # migration remains deterministic regardless of runtime constant edits.
        sa.CheckConstraint(
            "weight_kg >= 20 AND weight_kg <= 500",
            name="ck_body_weight_logs_positive_weight",
        ),
        sa.ForeignKeyConstraint(
            ["user_id"],
            ["users.id"],
            name="fk_body_weight_logs_user_id",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint(
            "user_id",
            "recorded_date",
            name="uq_body_weight_logs_user_date",
        ),
    )
    op.create_index(
        "ix_body_weight_logs_recorded_date",
        "body_weight_logs",
        ["recorded_date"],
        unique=False,
    )


def downgrade():
    op.drop_index("ix_body_weight_logs_recorded_date", table_name="body_weight_logs")
    op.drop_table("body_weight_logs")
