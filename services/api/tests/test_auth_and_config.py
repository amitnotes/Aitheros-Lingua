import datetime as dt

import jwt
import pytest

from app.config import Settings
from tests.conftest import SECRET, token


def test_missing_token_is_401(client):
    r = client.post("/v1/me/reviews", json={})
    assert r.status_code == 401
    assert r.json()["code"] == "unauthenticated"
    assert set(r.json()) == {"code", "message", "request_id", "retryable"}


def test_wrong_signature_is_401(client):
    bad = jwt.encode({"sub": "x", "exp": dt.datetime.now(dt.timezone.utc) + dt.timedelta(hours=1)},
                     "another-secret-0123456789abcdefghijk", algorithm="HS256")
    r = client.post("/v1/me/reviews", json={}, headers={"Authorization": f"Bearer {bad}"})
    assert r.status_code == 401


def test_expired_token_is_401(client):
    old = jwt.encode({"sub": "x", "exp": dt.datetime.now(dt.timezone.utc) - dt.timedelta(minutes=1)},
                     SECRET, algorithm="HS256")
    r = client.post("/v1/me/reviews", json={}, headers={"Authorization": f"Bearer {old}"})
    assert r.status_code == 401


def test_production_refuses_dev_secret():
    with pytest.raises(ValueError, match="DEV_AUTH_SECRET"):
        Settings(app_env="production", dev_auth_secret="x" * 32, auth_issuer="i", auth_audience="a",
                 auth_jwks_url="https://example.invalid/jwks").validate()


def test_production_requires_real_auth_config():
    with pytest.raises(ValueError, match="fail closed"):
        Settings(app_env="production").validate()


def test_feature_flags_default_off():
    flags = Settings().feature_flags
    assert flags and not any(flags.values())
