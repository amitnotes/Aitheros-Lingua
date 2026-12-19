import dataclasses
import uuid

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

from app.config import Settings
from app.db import Base
from app.main import create_app
from tests.conftest import SECRET, Clock, T0, token


class FakeTutor:
    mode = "demo"
    model_version = "fake-tutor-1"

    def __init__(self, reply="Être means to be. Je suis = I am."):
        self.reply = reply
        self.calls = []

    def answer(self, question):
        self.calls.append(question)
        return self.reply


class BrokenTutor(FakeTutor):
    def answer(self, question):
        from app.errors import ApiError
        raise ApiError(502, "tutor_unavailable", "The tutor is unavailable right now. Try again later.", True)


def _client(tmp_path, tutor, limit=2, coach=True, clock=None):
    url = f"sqlite:///{tmp_path}/t.db"
    engine = create_engine(url, future=True, connect_args={"check_same_thread": False})
    Base.metadata.create_all(engine)
    flags = dict(Settings().feature_flags)
    flags["coach_live"] = coach
    settings = Settings(app_env="test", database_url=url, dev_auth_secret=SECRET,
                        feature_flags=flags, tutor_monthly_call_limit=limit)
    app = create_app(settings, session_factory=sessionmaker(bind=engine, expire_on_commit=False, future=True),
                     clock=clock or Clock(T0), tutor_provider=tutor)
    return TestClient(app)


@pytest.fixture()
def auth():
    return {"Authorization": f"Bearer {token('tutor-user')}"}


def test_tutor_is_off_until_the_coach_flag_is_on(tmp_path, auth):
    c = _client(tmp_path, FakeTutor(), coach=False)
    r = c.post("/v1/me/tutor", json={"question": "Qu'est-ce que être?"}, headers=auth)
    assert r.status_code == 403 and r.json()["code"] == "feature_off"


def test_tutor_needs_a_monthly_budget(tmp_path, auth):
    c = _client(tmp_path, FakeTutor(), limit=0)
    r = c.post("/v1/me/tutor", json={"question": "hello"}, headers=auth)
    assert r.status_code == 403 and r.json()["code"] == "tutor_disabled"


def test_tutor_without_a_key_fails_closed(tmp_path, auth):
    c = _client(tmp_path, None)
    r = c.post("/v1/me/tutor", json={"question": "hello"}, headers=auth)
    assert r.status_code == 503 and r.json()["code"] == "tutor_not_configured"


def test_answer_is_labelled_with_mode_and_model(tmp_path, auth):
    fake = FakeTutor()
    c = _client(tmp_path, fake)
    r = c.post("/v1/me/tutor", json={"question": "  Qu'est-ce que être?  "}, headers=auth).json()
    assert r["mode"] == "demo" and r["model_version"] == "fake-tutor-1"
    assert r["feedback"] is None and r["examples"] == []
    assert fake.calls == ["Qu'est-ce que être?"]  # trimmed


def test_monthly_limit_stops_further_calls(tmp_path, auth):
    fake = FakeTutor()
    c = _client(tmp_path, fake, limit=2)
    assert c.post("/v1/me/tutor", json={"question": "a"}, headers=auth).status_code == 200
    assert c.post("/v1/me/tutor", json={"question": "b"}, headers=auth).status_code == 200
    r = c.post("/v1/me/tutor", json={"question": "c"}, headers=auth)
    assert r.status_code == 429 and r.json()["code"] == "tutor_quota_exhausted"
    assert len(fake.calls) == 2


def test_failed_provider_call_still_uses_quota(tmp_path, auth):
    c = _client(tmp_path, BrokenTutor(), limit=1)
    r = c.post("/v1/me/tutor", json={"question": "a"}, headers=auth)
    assert r.status_code == 502
    again = c.post("/v1/me/tutor", json={"question": "a"}, headers=auth)
    assert again.status_code == 429


@pytest.mark.parametrize("bad", ["", "   ", "x" * 501, 42, None])
def test_question_is_validated(tmp_path, auth, bad):
    c = _client(tmp_path, FakeTutor())
    r = c.post("/v1/me/tutor", json={"question": bad}, headers=auth)
    assert r.status_code == 400 and r.json()["code"] == "invalid_field"


def test_coach_flag_is_read_from_the_environment(monkeypatch):
    from app.config import Settings as S
    monkeypatch.setenv("FEATURE_COACH_LIVE", "true")
    assert S.from_env().feature_flags["coach_live"] is True
    monkeypatch.setenv("FEATURE_COACH_LIVE", "false")
    assert S.from_env().feature_flags["coach_live"] is False
    monkeypatch.delenv("FEATURE_COACH_LIVE")
    assert S.from_env().feature_flags["coach_live"] is False
