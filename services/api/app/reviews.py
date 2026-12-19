"""Review writes: idempotent by event_id, validated, replayed deterministically."""
from __future__ import annotations

import datetime as dt
import uuid
from dataclasses import dataclass

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from .db import Learner, ReviewEvent, ReviewState
from .errors import conflict, invalid
from .scheduling import (RATINGS, SCHEDULER_VERSION, apply_review, card_from_json, outcome_of,
                         replay, _as_utc)

CLOCK_SKEW_TOLERANCE = dt.timedelta(minutes=5)


@dataclass(frozen=True)
class ReviewResult:
    event_id: str
    duplicate: bool
    item_id: str
    course_id: str
    due_at: dt.datetime
    interval_days: float
    state: str
    state_revision: int
    scheduler_version: str
    clock_skew: bool


def parse_uuid(value: str, field: str) -> str:
    try:
        return str(uuid.UUID(str(value)))
    except (ValueError, TypeError, AttributeError) as exc:
        raise invalid(f"{field} must be a UUID", "invalid_field") from exc


def parse_time(value: str, field: str) -> dt.datetime:
    try:
        t = dt.datetime.fromisoformat(str(value).replace("Z", "+00:00"))
    except ValueError as exc:
        raise invalid(f"{field} must be an ISO 8601 timestamp", "invalid_field") from exc
    if t.tzinfo is None:
        raise invalid(f"{field} must include a timezone", "invalid_field")
    return t.astimezone(dt.timezone.utc)


def record_review(
    session: Session,
    *,
    learner: Learner,
    course_id: str,
    catalogue: dict[str, set[str]],
    body: dict,
    received_at: dt.datetime,
) -> ReviewResult:
    if course_id not in catalogue:
        raise invalid("unknown or inactive course", "unknown_course")
    event_id = parse_uuid(body.get("event_id"), "event_id")
    device_id = parse_uuid(body.get("device_id"), "device_id")
    item_id = body.get("item_id")
    if item_id not in catalogue[course_id]:
        raise invalid("unknown item for this course", "unknown_item")
    rating = body.get("rating")
    if rating not in RATINGS:
        raise invalid("rating must be again, hard, good or easy", "invalid_rating")
    occurred = parse_time(body.get("occurred_at"), "occurred_at")

    existing = session.scalar(
        select(ReviewEvent).where(ReviewEvent.learner_id == learner.id, ReviewEvent.event_id == event_id)
    )
    if existing is not None:
        if (existing.item_id, existing.rating, existing.course_id) != (item_id, rating, course_id):
            raise conflict("event_id was already used with a different payload")
        return _result(session, learner.id, existing, duplicate=True)

    skew = occurred > received_at + CLOCK_SKEW_TOLERANCE
    effective = received_at if skew else occurred
    event = ReviewEvent(
        learner_id=learner.id,
        event_id=event_id,
        course_id=course_id,
        item_id=item_id,
        rating=rating,
        occurred_at=occurred,
        effective_at=effective,
        clock_skew=skew,
        device_id=device_id,
        scheduler_version=SCHEDULER_VERSION,
        received_at=received_at,
    )
    session.add(event)
    session.flush()
    _rebuild_state(session, learner.id, course_id, item_id, latest=event)
    return _result(session, learner.id, event, duplicate=False)


def _rebuild_state(session: Session, learner_id: str, course_id: str, item_id: str,
                   latest: ReviewEvent | None = None) -> ReviewState:
    """Recompute derived state for one item.

    Fast path: when the new event is strictly the latest in effective time and a state
    already exists, apply one FSRS step to the stored card. Result is identical to a full
    replay because replay is an ordered fold. Anything else (late or tied events) replays all.
    """
    state = session.get(ReviewState, (learner_id, course_id, item_id))
    if latest is not None and state is not None and state.state_revision > 0:
        previous_latest = session.scalar(
            select(func.max(ReviewEvent.effective_at)).where(
                ReviewEvent.learner_id == learner_id,
                ReviewEvent.course_id == course_id,
                ReviewEvent.item_id == item_id,
                ReviewEvent.seq != latest.seq,
            )
        )
        if previous_latest is None or _as_utc(latest.effective_at) > _as_utc(previous_latest):
            card = apply_review(card_from_json(state.card_json), latest.rating, latest.effective_at)
            _store(state, outcome_of(card), state.state_revision + 1)
            session.flush()
            return state

    events = session.scalars(
        select(ReviewEvent).where(
            ReviewEvent.learner_id == learner_id,
            ReviewEvent.course_id == course_id,
            ReviewEvent.item_id == item_id,
        )
    ).all()
    outcome = replay([(e.effective_at, e.rating) for e in events])
    if state is None:
        state = ReviewState(learner_id=learner_id, course_id=course_id, item_id=item_id)
        session.add(state)
    _store(state, outcome, len(events))
    session.flush()
    return state


def _store(state: ReviewState, outcome, revision: int) -> None:
    state.card_json = outcome.card_json
    state.due_at = outcome.due_at
    state.interval_days = outcome.interval_days
    state.state = outcome.state
    state.state_revision = revision
    state.scheduler_version = SCHEDULER_VERSION


def _result(session: Session, learner_id: str, event: ReviewEvent, duplicate: bool) -> ReviewResult:
    state = session.get(ReviewState, (learner_id, event.course_id, event.item_id))
    assert state is not None
    # SQLite returns naive datetimes; PostgreSQL returns aware ones. Normalise to UTC.
    due = state.due_at if state.due_at.tzinfo else state.due_at.replace(tzinfo=dt.timezone.utc)
    return ReviewResult(
        event_id=event.event_id,
        duplicate=duplicate,
        item_id=event.item_id,
        course_id=event.course_id,
        due_at=due,
        interval_days=state.interval_days,
        state=state.state,
        state_revision=state.state_revision,
        scheduler_version=state.scheduler_version,
        clock_skew=event.clock_skew,
    )
