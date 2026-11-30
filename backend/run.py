"""
run.py — Application entry point.

Usage:
    python run.py

The app factory pattern keeps the app testable: tests can call
create_app() with a custom config and get a fresh Flask instance.
"""

from app import create_app

app = create_app()

if __name__ == "__main__":
    app.run(debug=True, host="0.0.0.0", port=5000)
