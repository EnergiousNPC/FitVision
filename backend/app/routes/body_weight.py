"""
routes/body_weight.py — Body weight tracking endpoints.

POST   /api/body-weight       — record or update body weight for a date
GET    /api/body-weight       — list authenticated user's records + summary
PUT    /api/body-weight/<id>  — update an owned body weight record
DELETE /api/body-weight/<id>  — delete an owned body weight record
"""

from datetime import date
from decimal import Decimal, InvalidOperation, ROUND_HALF_UP
import re

from flask import Blueprint, request
from flask_jwt_extended import get_jwt_identity, jwt_required
from sqlalchemy.exc import IntegrityError

from ..extensions import db
from ..models.body_weight_log import (
    BodyWeightLog,
    MAX_BODY_WEIGHT_KG,
    MIN_BODY_WEIGHT_KG,
)
from ..utils.responses import error, success

body_weight_bp = Blueprint("body_weight", __name__)


def _parse_weight(raw) -> Decimal | None:
    if raw is None or isinstance(raw, bool):
        return None
    try:
        dec = Decimal(str(raw).strip())
    except (InvalidOperation, ValueError):
        return None
    if not dec.is_finite():
        return None
    if dec < Decimal(str(MIN_BODY_WEIGHT_KG)) or dec > Decimal(str(MAX_BODY_WEIGHT_KG)):
        return None
    return dec.quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)


_ISO_DATE_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")


def _parse_date(raw) -> date | None:
    if not isinstance(raw, str):
        return None
    cleaned = raw.strip()
    if not _ISO_DATE_RE.fullmatch(cleaned):
        return None
    try:
        return date.fromisoformat(cleaned)
    except ValueError:
        return None


def _parse_note(raw) -> tuple[bool, str | None]:
    if raw is None:
        return True, None
    if not isinstance(raw, str):
        return False, None
    cleaned = raw.strip()
    return True, cleaned if cleaned else None


def _build_summary(records_desc: list[BodyWeightLog]) -> dict:
    if not records_desc:
        return {
            "count": 0,
            "latest_weight_kg": None,
            "previous_weight_kg": None,
            "change_from_previous_kg": None,
            "total_change_kg": None,
        }

    latest = float(records_desc[0].weight_kg)
    first = float(records_desc[-1].weight_kg)
    previous = float(records_desc[1].weight_kg) if len(records_desc) > 1 else None
    change_prev = round(latest - previous, 2) if previous is not None else None
    total_change = round(latest - first, 2) if len(records_desc) > 1 else None

    return {
        "count": len(records_desc),
        "latest_weight_kg": latest,
        "previous_weight_kg": previous,
        "change_from_previous_kg": change_prev,
        "total_change_kg": total_change,
    }


@body_weight_bp.route("", methods=["POST"])
@jwt_required()
def create_or_upsert_body_weight():
    user_id = int(get_jwt_identity())
    data = request.get_json(silent=True)
    if not isinstance(data, dict):
        return error("Request body must be a JSON object.", 400)

    weight = _parse_weight(data.get("weight_kg"))
    if weight is None:
        return error(
            f"weight_kg must be between {MIN_BODY_WEIGHT_KG:g} and {MAX_BODY_WEIGHT_KG:g} kg.",
            400,
        )

    recorded_date = _parse_date(data.get("recorded_date"))
    if recorded_date is None:
        return error("recorded_date must be a valid YYYY-MM-DD date.", 400)

    note_ok, note = _parse_note(data.get("note"))
    if not note_ok:
        return error("note must be a string or null.", 400)

    existing = BodyWeightLog.query.filter_by(
        user_id=user_id, recorded_date=recorded_date
    ).first()
    if existing:
        return error("A body weight record already exists for that date.", 409)

    record = BodyWeightLog(
        user_id=user_id,
        weight_kg=weight,
        recorded_date=recorded_date,
        note=note,
    )
    db.session.add(record)
    try:
        db.session.commit()
    except IntegrityError:
        db.session.rollback()
        return error("A body weight record already exists for that date.", 409)
    db.session.refresh(record)
    return success(record.to_dict(), 201)


@body_weight_bp.route("", methods=["GET"])
@jwt_required()
def list_body_weight():
    user_id = int(get_jwt_identity())
    records = (
        BodyWeightLog.query
        .filter_by(user_id=user_id)
        .order_by(BodyWeightLog.recorded_date.desc(), BodyWeightLog.id.desc())
        .all()
    )
    return success({
        "records": [r.to_dict() for r in records],
        "summary": _build_summary(records),
    })


@body_weight_bp.route("/<int:record_id>", methods=["PUT"])
@jwt_required()
def update_body_weight(record_id: int):
    user_id = int(get_jwt_identity())
    record = BodyWeightLog.query.filter_by(id=record_id, user_id=user_id).first()
    if not record:
        return error("Body weight record not found.", 404)

    data = request.get_json(silent=True)
    if not isinstance(data, dict):
        return error("Request body must be a JSON object.", 400)

    if "weight_kg" in data:
        weight = _parse_weight(data.get("weight_kg"))
        if weight is None:
            return error(
                f"weight_kg must be between {MIN_BODY_WEIGHT_KG:g} and {MAX_BODY_WEIGHT_KG:g} kg.",
                400,
            )
        record.weight_kg = weight

    if "recorded_date" in data:
        recorded_date = _parse_date(data.get("recorded_date"))
        if recorded_date is None:
            return error("recorded_date must be a valid YYYY-MM-DD date.", 400)
        record.recorded_date = recorded_date

    if "note" in data:
        note_ok, note = _parse_note(data.get("note"))
        if not note_ok:
            return error("note must be a string or null.", 400)
        record.note = note

    try:
        db.session.commit()
    except IntegrityError:
        db.session.rollback()
        return error("A body weight record already exists for that date.", 409)

    db.session.refresh(record)
    return success(record.to_dict(), 200)


@body_weight_bp.route("/<int:record_id>", methods=["DELETE"])
@jwt_required()
def delete_body_weight(record_id: int):
    user_id = int(get_jwt_identity())
    record = BodyWeightLog.query.filter_by(id=record_id, user_id=user_id).first()
    if not record:
        return error("Body weight record not found.", 404)

    db.session.delete(record)
    db.session.commit()
    return success({"deleted": True, "id": record_id})
