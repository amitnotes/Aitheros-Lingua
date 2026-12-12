"""Plans are data in the database, not app code. Prices are proposed; no billing is live."""
from app.db import Plan


def test_plans_served_from_database_in_order(client):
    body = client.get("/v1/plans").json()
    assert [p["id"] for p in body["plans"]] == ["free", "plus", "ai_pro"]
    assert body["plans"][1]["price_inr"] == 149
    assert "No live billing" in body["notice"]


def test_database_edit_changes_served_price_without_redeploy(client):
    with client.app.state.sessions() as s:
        s.get(Plan, "plus").price_inr = 199
        s.commit()
    plus = next(p for p in client.get("/v1/plans").json()["plans"] if p["id"] == "plus")
    assert plus["price_inr"] == 199


def test_inactive_plan_is_hidden(client):
    with client.app.state.sessions() as s:
        s.get(Plan, "ai_pro").active = False
        s.commit()
    ids = [p["id"] for p in client.get("/v1/plans").json()["plans"]]
    assert "ai_pro" not in ids
