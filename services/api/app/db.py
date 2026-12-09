"""Learner-owned tables. Every learner row is scoped by learner_id from verified auth."""
from __future__ import annotations

import datetime as dt

from sqlalchemy import DateTime, Float, ForeignKey, Integer, String, Boolean, UniqueConstraint, create_engine
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column, sessionmaker


class Base(DeclarativeBase):
    pass


def utcnow() -> dt.datetime:
    return dt.datetime.now(dt.timezone.utc)


class Learner(Base):
    __tablename__ = "learners"
    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    auth_subject: Mapped[str] = mapped_column(String(255), unique=True)
    timezone: Mapped[str] = mapped_column(String(64), default="UTC")
    created_at: Mapped[dt.datetime] = mapped_column(DateTime(timezone=True), default=utcnow)


class ReviewEvent(Base):
    """Append-only. Duplicate event_ids per learner are rejected (idempotent writes)."""

    __tablename__ = "review_events"
    __table_args__ = (UniqueConstraint("learner_id", "event_id", name="uq_review_event"),)
    seq: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    learner_id: Mapped[str] = mapped_column(ForeignKey("learners.id"), index=True)
    event_id: Mapped[str] = mapped_column(String(36))
    course_id: Mapped[str] = mapped_column(String(64))
    item_id: Mapped[str] = mapped_column(String(64))
    rating: Mapped[str] = mapped_column(String(8))
    occurred_at: Mapped[dt.datetime] = mapped_column(DateTime(timezone=True))
    effective_at: Mapped[dt.datetime] = mapped_column(DateTime(timezone=True))
    clock_skew: Mapped[bool] = mapped_column(Boolean, default=False)
    device_id: Mapped[str] = mapped_column(String(36))
    scheduler_version: Mapped[str] = mapped_column(String(64))
    received_at: Mapped[dt.datetime] = mapped_column(DateTime(timezone=True), default=utcnow)


class ReviewState(Base):
    """Derived from events. Replaced on every replay; never the source of truth."""

    __tablename__ = "review_states"
    learner_id: Mapped[str] = mapped_column(ForeignKey("learners.id"), primary_key=True)
    course_id: Mapped[str] = mapped_column(String(64), primary_key=True)
    item_id: Mapped[str] = mapped_column(String(64), primary_key=True)
    card_json: Mapped[str] = mapped_column(String(2000))
    due_at: Mapped[dt.datetime] = mapped_column(DateTime(timezone=True))
    interval_days: Mapped[float] = mapped_column(Float)
    state: Mapped[str] = mapped_column(String(16))
    state_revision: Mapped[int] = mapped_column(Integer)
    scheduler_version: Mapped[str] = mapped_column(String(64))


def make_engine(url: str):
    kwargs = {"connect_args": {"check_same_thread": False}} if url.startswith("sqlite") else {}
    engine = create_engine(url, future=True, **kwargs)
    Base.metadata.create_all(engine)
    return engine


def make_session_factory(url: str):
    return sessionmaker(bind=make_engine(url), expire_on_commit=False, future=True)
