import hashlib
import uuid

from app import packs
from tests.conftest import token

COURSE = "master-french"


def ev(item="lem-etre", rating="good", when="2026-12-09T08:00:00Z", event_id=None):
    return {
        "event_id": event_id or str(uuid.uuid4()),
        "course_id": COURSE,
        "item_id": item,
        "rating": rating,
        "occurred_at": when,
        "device_id": str(uuid.UUID(int=7)),
        "scheduler_version": "client-p0",
    }


def test_courses_lists_master_french_only(client):
    r = client.get("/v1/courses")
    assert r.status_code == 200
    ids = [c["id"] for c in r.json()["courses"]]
    assert ids == [COURSE]


def test_pack_signature_verifies_with_published_key(client):
    r = client.get(f"/v1/courses/{COURSE}/packs")
    v = r.json()["versions"][0]
    assert v["manifest"]["status"] == "DEMO"
    assert v["download_url"] is None
    pub = client.app.state.pack_public_key
    assert packs.verify(packs.canonical(v["manifest"]), v["signature_ed25519_b64"], pub)
    assert v["manifest_sha256"] == hashlib.sha256(packs.canonical(v["manifest"])).hexdigest()


def test_review_is_scheduled_and_reported(client, auth):
    r = client.post("/v1/me/reviews", json=ev(), headers=auth)
    assert r.status_code == 200, r.text
    body = r.json()
    assert body["duplicate"] is False
    assert body["state_revision"] == 1
    assert body["scheduler_version"].startswith("fsrs-6.3.4")
    assert body["interval_days"] > 0


def test_same_event_id_is_idempotent(client, auth):
    e = ev()
    first = client.post("/v1/me/reviews", json=e, headers=auth).json()
    again = client.post("/v1/me/reviews", json=e, headers=auth).json()
    assert first["duplicate"] is False
    assert again["duplicate"] is True
    assert again["state_revision"] == first["state_revision"] == 1


def test_event_id_reuse_with_different_payload_is_409(client, auth):
    e = ev()
    client.post("/v1/me/reviews", json=e, headers=auth)
    changed = dict(e, rating="again")
    r = client.post("/v1/me/reviews", json=changed, headers=auth)
    assert r.status_code == 409
    assert r.json()["code"] == "conflict"


def test_unknown_item_course_rating_and_ids_are_400(client, auth):
    assert client.post("/v1/me/reviews", json=ev(item="nope"), headers=auth).json()["code"] == "unknown_item"
    bad_course = dict(ev(), course_id="english-course")
    assert client.post("/v1/me/reviews", json=bad_course, headers=auth).json()["code"] == "unknown_course"
    assert client.post("/v1/me/reviews", json=ev(rating="perfect"), headers=auth).json()["code"] == "invalid_rating"
    assert client.post("/v1/me/reviews", json=dict(ev(), event_id="not-a-uuid"), headers=auth).json()["code"] == "invalid_field"
    assert client.post("/v1/me/reviews", json=dict(ev(), occurred_at="2026-12-09T08:00:00"), headers=auth).status_code == 400


def test_future_time_is_clamped_and_flagged(client, auth, clock):
    r = client.post("/v1/me/reviews", json=ev(when="2030-01-01T00:00:00Z"), headers=auth).json()
    assert r["clock_skew"] is True
    # Effective time is the receipt time (09:00 UTC), so a first Good is due 10 minutes later.
    assert r["due_at"].startswith("2026-12-09T09:10:00")


def test_learners_are_isolated(client, auth):
    other = {"Authorization": f"Bearer {token('learner-b')}"}
    client.post("/v1/me/reviews", json=ev(item="lem-avoir"), headers=auth)
    sync_b = client.post("/v1/me/sync", json={"device_id": str(uuid.UUID(int=9)), "cursor": "0", "events": []},
                         headers=other).json()
    assert sync_b["changes"] == []
    sync_a = client.post("/v1/me/sync", json={"device_id": str(uuid.UUID(int=9)), "cursor": "0", "events": []},
                         headers=auth).json()
    assert [c["item_id"] for c in sync_a["changes"]] == ["lem-avoir"]
