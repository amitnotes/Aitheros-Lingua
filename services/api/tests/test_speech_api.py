import base64
import uuid

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

from app.config import Settings
from app.db import Base
from app.main import create_app
from tests.conftest import SECRET, Clock, T0, token


class FakeTranscriber:
    mode = "demo"
    model_version = "fake-stt-1"

    def transcribe(self, audio, language):
        return "je suis"


def _client(tmp_path, transcriber, on=True):
    url = f"sqlite:///{tmp_path}/s.db"
    engine = create_engine(url, future=True, connect_args={"check_same_thread": False})
    Base.metadata.create_all(engine)
    flags = dict(Settings().feature_flags)
    flags["transcription_live"] = on
    settings = Settings(app_env="test", database_url=url, dev_auth_secret=SECRET, feature_flags=flags)
    app = create_app(settings, session_factory=sessionmaker(bind=engine, expire_on_commit=False, future=True),
                     clock=Clock(T0), transcriber=transcriber)
    return TestClient(app)


@pytest.fixture()
def auth():
    return {"Authorization": f"Bearer {token('speech-user')}"}


def _audio(data=b"\x00\x01"):
    return {"audio_b64": base64.b64encode(data).decode(), "language": "fr"}


def test_transcription_is_off_by_default(tmp_path, auth):
    c = _client(tmp_path, FakeTranscriber(), on=False)
    r = c.post("/v1/me/transcribe", json=_audio(), headers=auth)
    assert r.status_code == 403 and r.json()["code"] == "feature_off"


def test_no_model_fails_closed(tmp_path, auth):
    c = _client(tmp_path, None)
    r = c.post("/v1/me/transcribe", json=_audio(), headers=auth)
    assert r.status_code == 503


def test_transcript_is_labelled_and_never_scored(tmp_path, auth):
    c = _client(tmp_path, FakeTranscriber())
    r = c.post("/v1/me/transcribe", json=_audio(), headers=auth).json()
    assert r["transcript"] == "je suis"
    assert r["mode"] == "demo" and r["assessment"] == "transcript-only"
    assert "score" not in r


@pytest.mark.parametrize("body", [{"audio_b64": ""}, {"audio_b64": "%%%"}, {"audio_b64": 5}, {}])
def test_bad_audio_is_rejected(tmp_path, auth, body):
    c = _client(tmp_path, FakeTranscriber())
    r = c.post("/v1/me/transcribe", json=body, headers=auth)
    assert r.status_code == 400 and r.json()["code"] == "invalid_field"


def test_oversized_audio_is_rejected(tmp_path, auth):
    c = _client(tmp_path, FakeTranscriber())
    r = c.post("/v1/me/transcribe", json=_audio(b"x" * 2_000_001), headers=auth)
    assert r.status_code == 413 and r.json()["code"] == "audio_too_large"
