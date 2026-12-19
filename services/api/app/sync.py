"""POST /v1/me/sync: batches of at most 100 events, deduplicated by event_id."""
from __future__ import annotations

import datetime as dt

from sqlalchemy import select
from sqlalchemy.orm import Session

from .db import Learner, ReviewEvent, ReviewState
from .errors import ApiError, invalid
from .reviews import record_review

MAX_BATCH = 100


def _parse_cursor(value) -> int:
    try:
        cursor = int(str(value))
    except ValueError:
        raise invalid("cursor must be a whole number", "invalid_field") from None
    if cursor < 0:
        raise invalid("cursor must not be negative", "invalid_field")
    return cursor


def process(
    session: Session,
    *,
    learner: Learner,
    catalogue: dict[str, set[str]],
    body: dict,
    received_at: dt.datetime,
) -> dict:
    events = body.get("events")
    if not isinstance(events, list):
        raise invalid("events must be a list", "invalid_field")
    if len(events) > MAX_BATCH:
        raise ApiError(400, "batch_too_large", f"at most {MAX_BATCH} events per request", False)
    accepted: list[str] = []
    duplicates: list[str] = []
    rejected: list[dict] = []
    for raw in events:
        event_id = str(raw.get("event_id", "")) if isinstance(raw, dict) else ""
        try:
            result = record_review(
                session,
                learner=learner,
                course_id=str(raw.get("course_id", "")),
                catalogue=catalogue,
                body=raw,
                received_at=received_at,
            )
        except ApiError as err:
            rejected.append({"event_id": event_id, "code": err.code, "message": err.message})
            continue
        (duplicates if result.duplicate else accepted).append(result.event_id)
    session.flush()

    # Change feed: only items with an event after the client's cursor. A changed item
    # is sent with its full state, which is replayed from all of its events.
    cursor = _parse_cursor(body.get("cursor", "0"))
    touched = session.execute(
        select(ReviewEvent.course_id, ReviewEvent.item_id)
        .where(ReviewEvent.learner_id == learner.id, ReviewEvent.seq > cursor)
        .distinct()
    ).all()
    changes = []
    for course_id, item_id in sorted(touched):
        s = session.get(ReviewState, (learner.id, course_id, item_id))
        if s is None:
            continue
        changes.append(
            {
                "course_id": s.course_id,
                "item_id": s.item_id,
                "due_at": s.due_at.isoformat(),
                "interval_days": s.interval_days,
                "state": s.state,
                "state_revision": s.state_revision,
                "scheduler_version": s.scheduler_version,
            }
        )
    last_seq = session.scalar(
        select(ReviewEvent.seq).where(ReviewEvent.learner_id == learner.id).order_by(ReviewEvent.seq.desc()).limit(1)
    ) or 0
    return {
        "accepted": accepted,
        "duplicates": duplicates,
        "rejected": rejected,
        "changes": changes,
        "next_cursor": str(last_seq),
    }
