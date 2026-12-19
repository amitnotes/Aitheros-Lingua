"""FSRS review scheduling via the pinned `fsrs` library (MIT, version in requirements.txt).

Scheduling is a pure function of the ordered review history, so replaying events in
effective-time order gives the same state every time (out-of-order sync is safe).
The client-side P0 scheduler is a different algorithm and must not be mixed with these
states; every stored state records its scheduler_version.
"""
from __future__ import annotations

import datetime as dt
import json
from dataclasses import dataclass
from importlib.metadata import version as _pkg_version

from fsrs import Card, Rating, Scheduler, State

SCHEDULER_VERSION = f"fsrs-{_pkg_version('fsrs')}-default-params"

RATINGS = {
    "again": Rating.Again,
    "hard": Rating.Hard,
    "good": Rating.Good,
    "easy": Rating.Easy,
}


@dataclass(frozen=True)
class Outcome:
    card_json: str
    due_at: dt.datetime
    interval_days: float
    state: str


def _as_utc(t: dt.datetime) -> dt.datetime:
    return t.replace(tzinfo=dt.timezone.utc) if t.tzinfo is None else t.astimezone(dt.timezone.utc)


def _state_name(s: State) -> str:
    return s.name.lower()


def apply_review(card: Card, rating: str, when: dt.datetime) -> Card:
    """One FSRS review step. Deterministic: fuzzing is disabled."""
    scheduler = Scheduler(enable_fuzzing=False)
    updated, _log = scheduler.review_card(card, RATINGS[rating], _as_utc(when))
    return updated


def outcome_of(card: Card) -> Outcome:
    due = _as_utc(card.due)
    last = _as_utc(card.last_review) if card.last_review else due
    interval_days = max((due - last).total_seconds() / 86400.0, 0.0)
    return Outcome(
        card_json=json.dumps(card.to_dict(), sort_keys=True),
        due_at=due,
        interval_days=round(interval_days, 6),
        state=_state_name(card.state),
    )


def card_from_json(card_json: str) -> Card:
    return Card.from_dict(json.loads(card_json))


def replay(history: list[tuple[dt.datetime, str]]) -> Outcome:
    """Full replay in time order (history: (effective_time, rating)). Used when order is not simple."""
    card = Card(card_id=0)
    for when, rating in sorted(((_as_utc(t), r) for t, r in history), key=lambda p: (p[0], p[1])):
        card = apply_review(card, rating, when)
    return outcome_of(card)
