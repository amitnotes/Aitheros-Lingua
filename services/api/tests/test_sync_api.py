import uuid

from tests.conftest import token
from tests.test_reviews_api import ev


def _sync(client, auth, events):
    return client.post("/v1/me/sync", json={"device_id": str(uuid.UUID(int=3)), "cursor": "0", "events": events},
                       headers=auth)


def test_batch_over_100_is_rejected(client, auth):
    r = _sync(client, auth, [ev() for _ in range(101)])
    assert r.status_code == 400
    assert r.json()["code"] == "batch_too_large"


def test_mixed_batch_reports_accepted_duplicates_and_rejections(client, auth):
    good = ev(item="lem-etre")
    dup = dict(good)
    bad = ev(item="missing-item")
    r = _sync(client, auth, [good, dup, bad]).json()
    assert r["accepted"] == [good["event_id"]]
    assert r["duplicates"] == [good["event_id"]]
    assert [x["code"] for x in r["rejected"]] == ["unknown_item"]
    assert r["next_cursor"] != "0"


def test_out_of_order_sync_gives_same_state_as_in_order(client, auth):
    e1 = ev(item="lem-aller", rating="good", when="2026-12-01T10:00:00Z")
    e2 = ev(item="lem-aller", rating="good", when="2026-12-05T10:00:00Z")
    e3 = ev(item="lem-aller", rating="again", when="2026-12-07T10:00:00Z")
    _sync(client, auth, [e1, e2, e3])
    in_order = [c for c in _sync(client, auth, []).json()["changes"] if c["item_id"] == "lem-aller"][0]

    other_user = {"Authorization": f"Bearer {token('learner-z')}"}
    _sync(client, other_user, [e3, e1, e2])
    shuffled = [c for c in _sync(client, other_user, []).json()["changes"] if c["item_id"] == "lem-aller"][0]
    assert in_order["due_at"] == shuffled["due_at"]
    assert in_order["interval_days"] == shuffled["interval_days"]
    assert in_order["state"] == shuffled["state"]
    assert in_order["state_revision"] == shuffled["state_revision"] == 3




def test_change_feed_returns_only_items_changed_after_cursor(client, auth):
    first = _sync(client, auth, [ev(item="lem-etre", rating="good")]).json()
    cursor = first["next_cursor"]
    # Nothing new since the cursor: no changes.
    again = client.post("/v1/me/sync", json={"device_id": str(uuid.UUID(int=3)), "cursor": cursor, "events": []},
                        headers=auth).json()
    assert again["changes"] == []
    # One new review on another item: only that item comes back.
    new = ev(item="lem-avoir", rating="easy")
    later = client.post("/v1/me/sync", json={"device_id": str(uuid.UUID(int=3)), "cursor": cursor, "events": [new]},
                        headers=auth).json()
    assert [c["item_id"] for c in later["changes"]] == ["lem-avoir"]


def test_cursor_must_be_a_whole_number(client, auth):
    r = client.post("/v1/me/sync", json={"device_id": str(uuid.UUID(int=3)), "cursor": "abc", "events": []},
                    headers=auth)
    assert r.status_code == 400
    assert r.json()["code"] == "invalid_field"
