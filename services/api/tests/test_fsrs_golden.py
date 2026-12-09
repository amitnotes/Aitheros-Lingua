import datetime as dt
import json
import random
from pathlib import Path

from app.scheduling import SCHEDULER_VERSION, replay

VECTORS = json.loads((Path(__file__).parent / "golden" / "fsrs_vectors.json").read_text(encoding="utf-8"))


def _history(raw):
    return [(dt.datetime.fromisoformat(t), r) for t, r in raw]


def test_golden_vectors_match_pinned_library():
    assert VECTORS["scheduler_version"] == SCHEDULER_VERSION
    for name, case in VECTORS["cases"].items():
        out = replay(_history(case["history"]))
        assert out.due_at.isoformat() == case["due_at"], name
        assert out.interval_days == case["interval_days"], name
        assert out.state == case["state"], name


def test_replay_is_independent_of_input_order():
    for name, case in VECTORS["cases"].items():
        hist = _history(case["history"])
        shuffled = hist[:]
        random.Random(42).shuffle(shuffled)
        assert replay(shuffled) == replay(hist), name


def test_scheduler_version_names_the_pinned_library():
    assert SCHEDULER_VERSION.startswith("fsrs-6.3.4")
