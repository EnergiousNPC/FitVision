"""
app/__init__.py — Application factory.

create_app(env) is called by run.py and by pytest's conftest.
Keeping all wiring here (config, extensions, blueprints) makes the
app easy to test and avoids circular imports.
"""

import os
from flask import Flask
from .config import config_map, DevelopmentConfig
from .extensions import db, migrate, jwt, cors


def create_app(env: str = None) -> Flask:
    """
    Create and configure the Flask application.

    :param env: One of 'development', 'testing', 'production'.
                Defaults to the FLASK_ENV environment variable,
                falling back to 'development'.
    :returns: Configured Flask app instance.
    """
    app = Flask(__name__)

    # ── Select configuration ────────────────────────────────────────────────
    env = env or os.environ.get("FLASK_ENV", "development")
    config_class = config_map.get(env, DevelopmentConfig)
    app.config.from_object(config_class)

    # ── Initialise extensions ───────────────────────────────────────────────
    db.init_app(app)
    migrate.init_app(app, db)
    jwt.init_app(app)
    # Allow all origins in dev; restrict in production.
    cors.init_app(app, resources={r"/api/*": {"origins": "*"}})

    # ── Ensure upload folder exists ─────────────────────────────────────────
    os.makedirs(app.config["UPLOAD_FOLDER"], exist_ok=True)

    # ── Register blueprints ─────────────────────────────────────────────────
    from .routes.auth import auth_bp
    from .routes.profile import profile_bp
    from .routes.exercises import exercises_bp
    from .routes.plans import plans_bp
    from .routes.logs import logs_bp

    app.register_blueprint(auth_bp, url_prefix="/api/auth")
    app.register_blueprint(profile_bp, url_prefix="/api/profile")
    app.register_blueprint(exercises_bp, url_prefix="/api/exercises")
    app.register_blueprint(plans_bp, url_prefix="/api/plans")
    app.register_blueprint(logs_bp, url_prefix="/api/logs")

    # ── Health-check endpoint ───────────────────────────────────────────────
    @app.route("/api/health")
    def health():
        return {"status": "ok", "app": "FitVision AI"}

    return app
