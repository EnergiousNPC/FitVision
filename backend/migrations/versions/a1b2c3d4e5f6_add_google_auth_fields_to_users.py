"""add auth_provider and google_sub to users

Revision ID: a1b2c3d4e5f6
Revises: 93d0b5a6d550
Create Date: 2026-12-18 00:45:00.000000

"""
from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision = 'a1b2c3d4e5f6'
down_revision = '93d0b5a6d550'
branch_labels = None
depends_on = None


def upgrade():
    with op.batch_alter_table('users', schema=None) as batch_op:
        batch_op.drop_index(batch_op.f('ix_users_email'))
        batch_op.create_index(batch_op.f('ix_users_email'), ['email'], unique=False)
        batch_op.add_column(
            sa.Column(
                'auth_provider',
                sa.String(length=20),
                nullable=False,
                server_default='local',
            )
        )
        batch_op.add_column(
            sa.Column('google_sub', sa.String(length=255), nullable=True)
        )
        batch_op.alter_column(
            'password_hash',
            existing_type=sa.String(length=255),
            nullable=True,
        )
        batch_op.create_unique_constraint(
            'uq_users_email_auth_provider', ['email', 'auth_provider']
        )
        batch_op.create_unique_constraint(
            'uq_users_google_sub', ['google_sub']
        )


def downgrade():
    with op.batch_alter_table('users', schema=None) as batch_op:
        batch_op.drop_constraint('uq_users_google_sub', type_='unique')
        batch_op.drop_constraint('uq_users_email_auth_provider', type_='unique')
        batch_op.alter_column(
            'password_hash',
            existing_type=sa.String(length=255),
            nullable=False,
        )
        batch_op.drop_column('google_sub')
        batch_op.drop_column('auth_provider')
        batch_op.drop_index(batch_op.f('ix_users_email'))
        batch_op.create_index(batch_op.f('ix_users_email'), ['email'], unique=True)
