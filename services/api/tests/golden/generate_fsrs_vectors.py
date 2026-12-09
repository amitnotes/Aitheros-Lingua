"""Regenerates fsrs_vectors.json from the pinned fsrs library.

Run only when the pinned version changes, then review the diff. Vectors are regression
fixtures: they prove the server schedules the same way for the same history. They do
not prove client parity; the Dart client still uses the P0 scheduler (see docs/adr/0004).
"""
import datetime as dt
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from app.scheduling import SCHEDULER_VERSION, replay  # noqa: E402

T = dt.datetime(2026, 12, 9, 9, 0, tzinfo=dt.timezone.utc)
CASES = {
    "first_good": [(T, "good")],
    "good_then_good": [(T, "good"), (T + dt.timedelta(days=3), "good")],
    "again_then_easy": [(T, "again"), (T + dt.timedelta(minutes=10), "easy")],
    "hard_hard_hard": [(T, "hard"), (T + dt.timedelta(days=1), "hard"), (T + dt.timedelta(days=2), "hard")],
    "lapse_after_mastery": [(T, "easy"), (T + dt.timedelta(days=7), "easy"), (T + dt.timedelta(days=30), "again")],
}


def main():
    out = {"scheduler_version": SCHEDULER_VERSION, "cases": {}}
    for name, hist in CASES.items():
        o = replay(hist)
        out["cases"][name] = {
            "history": [[t.isoformat(), r] for t, r in hist],
            "due_at": o.due_at.isoformat(),
            "interval_days": o.interval_days,
            "state": o.state,
        }
    path = Path(__file__).with_name("fsrs_vectors.json")
    path.write_text(json.dumps(out, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print(f"wrote {path}")


if __name__ == "__main__":
    main()
