"""Learner-owned tables. Every learner row is scoped by learner_id from verified auth."""
from __future__ import annotations

import datetime as dt

from sqlalchemy import Boolean, DateTime, Float, ForeignKey, Integer, String, UniqueConstraint, create_engine, event, select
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


class TutorUsage(Base):
    """Tutor calls counted per calendar month (UTC). Counted before each paid call."""

    __tablename__ = "tutor_usage"
    month: Mapped[str] = mapped_column(String(7), primary_key=True)  # YYYY-MM
    calls: Mapped[int] = mapped_column(Integer, default=0)


class Plan(Base):
    """Subscription plans, editable in the database. Prices are proposed; billing is not live."""

    __tablename__ = "plans"
    id: Mapped[str] = mapped_column(String(64), primary_key=True)
    name: Mapped[str] = mapped_column(String(64))
    price_inr: Mapped[int] = mapped_column(Integer)  # whole rupees; 0 for free
    period: Mapped[str] = mapped_column(String(16))  # month | year | none
    description: Mapped[str] = mapped_column(String(200))
    sort_order: Mapped[int] = mapped_column(Integer, default=0)
    active: Mapped[bool] = mapped_column(Boolean, default=True)


DEFAULT_PLANS = [
    {"id": "free", "name": "Free", "price_inr": 0, "period": "none",
     "description": "Essential French learning", "sort_order": 1},
    {"id": "plus_monthly", "name": "Lingua Plus", "price_inr": 299, "period": "month",
     "description": "Monthly. Planned: extended lessons, pronunciation insights and AI tutor access.", "sort_order": 2},
    {"id": "plus_annual", "name": "Lingua Plus", "price_inr": 1999, "period": "year",
     "description": "Annual. Same features as monthly, billed once a year.", "sort_order": 3},
]


def seed_default_plans(session) -> None:
    """Insert the proposed plans only when the table is empty. Later edits in the DB are kept."""
    if session.scalar(select(Plan.id).limit(1)) is None:
        for row in DEFAULT_PLANS:
            session.add(Plan(**row))
        session.commit()


def make_engine(url: str):
    if url.startswith("sqlite"):
        engine = create_engine(url, future=True, connect_args={"check_same_thread": False, "timeout": 10})

        @event.listens_for(engine, "connect")
        def _sqlite_pragmas(dbapi_conn, _record):  # WAL: readers do not block the writer
            cur = dbapi_conn.cursor()
            cur.execute("PRAGMA journal_mode=WAL")
            cur.execute("PRAGMA synchronous=NORMAL")
            cur.execute("PRAGMA foreign_keys=ON")
            cur.close()
    else:
        engine = create_engine(url, future=True, pool_pre_ping=True, pool_size=5, max_overflow=10)
    Base.metadata.create_all(engine)
    return engine


def make_session_factory(url: str):
    return sessionmaker(bind=make_engine(url), expire_on_commit=False, future=True)
