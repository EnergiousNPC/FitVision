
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

    # Select configuration
    env = env or os.environ.get("FLASK_ENV", "development")
    config_class = config_map.get(env, DevelopmentConfig)
    app.config.from_object(config_class)

    # Validate production environment variables
    if env == "production":
        required_settings = [
            "DATABASE_URL",
            "SECRET_KEY",
            "JWT_SECRET_KEY",
        ]

        missing_settings = [
            setting
            for setting in required_settings
            if not os.environ.get(setting)
        ]

        if missing_settings:
            raise RuntimeError(
                f"Missing production settings: {', '.join(missing_settings)}"
            )

        weak_settings = [
            setting
            for setting in ("SECRET_KEY", "JWT_SECRET_KEY")
            if len(os.environ.get(setting, "")) < 32
        ]

        if weak_settings:
            raise RuntimeError(
                "Production secrets must be at least 32 characters: "
                f"{', '.join(weak_settings)}"
            )

    # Initialise extensions
    db.init_app(app)
    migrate.init_app(app, db)
    jwt.init_app(app)

    cors.init_app(
        app,
        resources={r"/api/*": {"origins": "*"}}
    )

    # Configure upload folder
    upload_folder = app.config["UPLOAD_FOLDER"]

    if env == "production":
        upload_folder = "/tmp/uploads"
        app.config["UPLOAD_FOLDER"] = upload_folder

    os.makedirs(upload_folder, exist_ok=True)

    # Register blueprints
    from .routes.auth import auth_bp
    from .routes.profile import profile_bp
    from .routes.exercises import exercises_bp
    from .routes.my_exercises import my_exercises_bp
    from .routes.plans import plans_bp
    from .routes.custom_plans import custom_plans_bp
    from .routes.logs import logs_bp
    from .routes.body_weight import body_weight_bp

    app.register_blueprint(auth_bp, url_prefix="/api/auth")
    app.register_blueprint(profile_bp, url_prefix="/api/profile")
    app.register_blueprint(exercises_bp, url_prefix="/api/exercises")
    app.register_blueprint(my_exercises_bp, url_prefix="/api/my-exercises")
    app.register_blueprint(plans_bp, url_prefix="/api/plans")
    app.register_blueprint(custom_plans_bp, url_prefix="/api/custom-plans")
    app.register_blueprint(logs_bp, url_prefix="/api/logs")
    app.register_blueprint(body_weight_bp, url_prefix="/api/body-weight")

    # Health-check endpoint
    @app.route("/api/health")
    def health():
        return {"status": "ok", "app": "FitVision AI"}

    return app
