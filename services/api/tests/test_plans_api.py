"""Plans are data in the database, not app code. Prices are proposed; no billing is live."""
from app.db import Plan


def test_plans_served_from_database_in_order(client):
    body = client.get("/v1/plans").json()
    assert [p["id"] for p in body["plans"]] == ["free", "plus_monthly", "plus_annual"]
    assert body["plans"][1]["price_inr"] == 299
    assert body["plans"][2]["price_inr"] == 1999
    assert "No live billing" in body["notice"]


def test_database_edit_changes_served_price_without_redeploy(client):
    with client.app.state.sessions() as s:
        s.get(Plan, "plus_monthly").price_inr = 249
        s.commit()
    plus = next(p for p in client.get("/v1/plans").json()["plans"] if p["id"] == "plus_monthly")
    assert plus["price_inr"] == 249


def test_inactive_plan_is_hidden(client):
    with client.app.state.sessions() as s:
        s.get(Plan, "plus_annual").active = False
        s.commit()
    ids = [p["id"] for p in client.get("/v1/plans").json()["plans"]]
    assert "plus_annual" not in ids
