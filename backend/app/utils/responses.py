"""
utils/responses.py — Helpers for consistent JSON responses.

Every route should use these helpers so the frontend always gets the
same JSON shape:
    Success: { "success": true,  "data": <payload> }
    Error:   { "success": false, "error": "<message>", "details": <opt> }
"""

from flask import jsonify


def success(data=None, status: int = 200):
    """Return a standardised success response."""
    return jsonify({"success": True, "data": data}), status


def error(message: str, status: int = 400, details=None):
    """Return a standardised error response."""
    body = {"success": False, "error": message}
    if details is not None:
        body["details"] = details
    return jsonify(body), status
