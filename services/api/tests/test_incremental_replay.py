"""The incremental fast path must match a full replay exactly (ordered fold equivalence)."""
import datetime as dt
import random

from app.scheduling import Card, apply_review, outcome_of, replay

T0 = dt.datetime(2026, 12, 9, 9, 0, tzinfo=dt.timezone.utc)
RATINGS = ["again", "hard", "good", "easy"]


def test_stepwise_equals_full_replay_for_random_histories():
    rng = random.Random(7)
    for _ in range(25):
        history = []
        card = Card(card_id=0)
        t = T0
        for _ in range(rng.randint(1, 12)):
            t = t + dt.timedelta(minutes=rng.randint(1, 60 * 24 * 3))
            r = rng.choice(RATINGS)
            history.append((t, r))
            card = apply_review(card, r, t)
        assert outcome_of(card) == replay(history)


def test_out_of_order_history_is_still_deterministic():
    history = [(T0 + dt.timedelta(days=2), "good"), (T0, "again"), (T0 + dt.timedelta(days=1), "easy")]
    assert replay(history) == replay(list(reversed(history)))
