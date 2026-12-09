import datetime as dt
import os
import sys
from pathlib import Path

import jwt
import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from app.config import Settings  # noqa: E402
from app.db import Base  # noqa: E402
from app.main import create_app  # noqa: E402

SECRET = "test-only-secret-not-for-production-0123456789"
T0 = dt.datetime(2026, 12, 9, 9, 0, tzinfo=dt.timezone.utc)


class Clock:
    def __init__(self, t):
        self.t = t

    def __call__(self):
        return self.t


def token(sub: str) -> str:
    now = dt.datetime.now(dt.timezone.utc)
    return jwt.encode({"sub": sub, "exp": now + dt.timedelta(hours=1)}, SECRET, algorithm="HS256")


@pytest.fixture()
def clock():
    return Clock(T0)


@pytest.fixture()
def client(clock, tmp_path):
    # TEST_DATABASE_URL lets the same contract tests run against PostgreSQL.
    url = os.environ.get("TEST_DATABASE_URL") or f"sqlite:///{tmp_path}/t.db"
    kwargs = {} if url.startswith("postgresql") else {"connect_args": {"check_same_thread": False}}
    engine = create_engine(url, future=True, **kwargs)
    Base.metadata.drop_all(engine)
    Base.metadata.create_all(engine)
    settings = Settings(app_env="test", database_url=url, dev_auth_secret=SECRET)
    app = create_app(settings, session_factory=sessionmaker(bind=engine, expire_on_commit=False, future=True), clock=clock)
    return TestClient(app)


@pytest.fixture()
def auth():
    return {"Authorization": f"Bearer {token('learner-a')}"}
