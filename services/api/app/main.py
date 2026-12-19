"""FastAPI application: /v1 courses, signed packs, reviews and sync.

Not built in M2 (feature flags off, routes absent): coach, voice, billing, sound lab.
"""
from __future__ import annotations

import base64
import json
import os
import uuid
from dataclasses import dataclass
from pathlib import Path

from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey, Ed25519PublicKey
from fastapi import Depends, FastAPI, Request
from fastapi.responses import JSONResponse
from sqlalchemy import select
from sqlalchemy.orm import Session, sessionmaker

from . import packs
from .auth import TokenVerifier, bearer, build_verifier
from .config import Settings
from .db import Learner, Plan, TutorUsage, make_session_factory, seed_default_plans, utcnow
from .errors import ApiError, invalid
from .reviews import record_review
from .sync import process as process_sync
from .speech import Transcriber, clean_audio
from .tutor import AnthropicProvider, TutorProvider, clean_question
from .scheduling import SCHEDULER_VERSION


@dataclass
class Published:
    course_id: str
    signed: packs.SignedPack


def _load_signing_key(settings: Settings) -> tuple[Ed25519PrivateKey, Ed25519PublicKey]:
    raw = os.environ.get("PACK_SIGNING_PRIVATE_KEY_B64")
    if raw:
        key = Ed25519PrivateKey.from_private_bytes(base64.b64decode(raw))
    elif settings.app_env == "production":
        raise ValueError("production requires PACK_SIGNING_PRIVATE_KEY_B64 (fail closed)")
    else:
        key = Ed25519PrivateKey.generate()  # development and tests only; not persisted
    return key, key.public_key()


def create_app(
    settings: Settings | None = None,
    session_factory: sessionmaker | None = None,
    clock=utcnow,
    tutor_provider: TutorProvider | None = None,
    transcriber: Transcriber | None = None,
) -> FastAPI:
    settings = settings or Settings.from_env()
    settings.validate()
    verifier: TokenVerifier = build_verifier(settings)
    sessions = session_factory or make_session_factory(settings.database_url)
    with sessions() as seed_session:
        seed_default_plans(seed_session)

    priv, pub = _load_signing_key(settings)
    if settings.pack_public_key_b64:
        pinned = base64.b64decode(settings.pack_public_key_b64)
        if pinned != pub.public_bytes(serialization.Encoding.Raw, serialization.PublicFormat.Raw):
            raise ValueError("PACK_PUBLIC_KEY_B64 does not match the signing key")

    manifest = packs.load_demo_manifest(Path(settings.fixture_path))
    signed = packs.sign(manifest, priv)
    if not packs.verify(signed.manifest_bytes, signed.signature_b64, pub):  # self-check
        raise RuntimeError("pack signature self-check failed")
    catalogue = {manifest["course_id"]: set(manifest["item_ids"])}
    published = {manifest["course_id"]: Published(manifest["course_id"], signed)}

    app = FastAPI(title="Aitheros Lingua API", version="0.2.0-m2")
    app.state.settings = settings
    app.state.pack_public_key = pub  # tests verify published signatures with this key
    app.state.sessions = sessions  # tests read and edit plan rows through this

    @app.exception_handler(ApiError)
    async def _api_error(request: Request, exc: ApiError):  # noqa: ARG001
        return JSONResponse(
            status_code=exc.status,
            content={"code": exc.code, "message": exc.message,
                     "request_id": request.state.request_id, "retryable": exc.retryable},
        )

    @app.middleware("http")
    async def _request_id(request: Request, call_next):
        request.state.request_id = str(uuid.uuid4())
        response = await call_next(request)
        response.headers["X-Request-ID"] = request.state.request_id
        return response

    def get_session():
        with sessions() as s:
            yield s

    def current_learner(request: Request, session: Session = Depends(get_session)) -> Learner:
        subject = verifier.subject(bearer(request.headers.get("authorization")))
        learner = session.scalar(select(Learner).where(Learner.auth_subject == subject))
        if learner is None:
            learner = Learner(id=str(uuid.uuid4()), auth_subject=subject, created_at=clock())
            session.add(learner)
            session.flush()
        return learner

    @app.get("/v1/health")
    def health():
        return {"status": "ok", "scheduler_version": SCHEDULER_VERSION}

    @app.get("/v1/courses")
    def courses():
        return {"courses": [
            {"id": cid, "slug": cid, "target_locale": p.signed.manifest["target_locale"],
             "supported_explanation_locales": [p.signed.manifest["explanation_locale"]],
             "status": p.signed.manifest["status"]}
            for cid, p in published.items()
        ]}

    @app.get("/v1/plans")
    def plans():
        with sessions() as session:
            rows = session.scalars(select(Plan).where(Plan.active.is_(True)).order_by(Plan.sort_order)).all()
        return {
            "plans": [{"id": r.id, "name": r.name, "price_inr": r.price_inr, "period": r.period,
                       "description": r.description} for r in rows],
            "notice": "Proposed plans and illustrative prices. No live billing.",
        }

    @app.get("/v1/courses/{course_id}/packs")
    def course_packs(course_id: str):
        p = published.get(course_id)
        if p is None:
            raise ApiError(404, "not_found", "unknown course", False)
        return {
            "versions": [{
                "version": p.signed.manifest["version"],
                "manifest": json.loads(p.signed.manifest_bytes),
                "manifest_sha256": p.signed.sha256,
                "signature_ed25519_b64": p.signed.signature_b64,
                "signature_alg": "Ed25519",
                "download_url": None,  # object storage is not provisioned yet
            }],
        }

    @app.post("/v1/me/reviews")
    async def post_review(request: Request, learner: Learner = Depends(current_learner),
                          session: Session = Depends(get_session)):
        body = await _json(request)
        course_id = str(body.get("course_id", ""))
        result = record_review(session, learner=learner, course_id=course_id, catalogue=catalogue,
                               body=body, received_at=clock())
        session.commit()
        return _review_json(result)

    if tutor_provider is None and settings.anthropic_api_key:
        tutor_provider = AnthropicProvider(settings.anthropic_api_key, settings.tutor_model)

    @app.post("/v1/me/tutor")
    async def post_tutor(request: Request, learner: Learner = Depends(current_learner),
                         session: Session = Depends(get_session)):
        if not settings.feature_flags.get("coach_live", False):
            raise ApiError(403, "feature_off", "The AI tutor is not switched on in this build.", False)
        if settings.tutor_monthly_call_limit <= 0:
            raise ApiError(403, "tutor_disabled", "The AI tutor has no monthly call budget set.", False)
        if tutor_provider is None:
            raise ApiError(503, "tutor_not_configured", "The AI tutor has no provider key on the server.", False)
        body = await _json(request)
        question = clean_question(body.get("question"))
        month = clock().strftime("%Y-%m")
        usage = session.get(TutorUsage, month)
        if usage is None:
            usage = TutorUsage(month=month, calls=0)
            session.add(usage)
        if usage.calls >= settings.tutor_monthly_call_limit:
            raise ApiError(429, "tutor_quota_exhausted", "This month's tutor limit is reached. Try next month.", False)
        usage.calls += 1  # counted before the paid call, so a failed call still uses quota
        session.commit()
        reply = tutor_provider.answer(question)
        return {
            "mode": tutor_provider.mode,
            "reply": reply,
            "examples": [],
            "feedback": None,
            "model_version": tutor_provider.model_version,
            "limitations": [
                "AI output is not reviewed by a teacher.",
                "The tutor does not score or change your progress.",
            ],
        }

    @app.post("/v1/me/transcribe")
    async def post_transcribe(request: Request, learner: Learner = Depends(current_learner)):
        if not settings.feature_flags.get("transcription_live", False):
            raise ApiError(403, "feature_off", "Speech transcription is not switched on in this build.", False)
        if transcriber is None:
            raise ApiError(503, "transcriber_not_configured", "No speech model is set on the server.", False)
        body = await _json(request)
        audio = clean_audio(_decode_audio(body.get("audio_b64")))
        language = body.get("language", "fr")
        if language not in {"fr", "en"}:
            raise invalid("language must be fr or en", "invalid_field")
        text = transcriber.transcribe(audio, language)
        # Transcript only. No pronunciation score is produced here.
        return {
            "mode": transcriber.mode,
            "transcript": text,
            "model_version": transcriber.model_version,
            "assessment": "transcript-only",
            "limitations": ["Transcription is not a pronunciation score."],
        }

    @app.post("/v1/me/sync")
    async def post_sync(request: Request, learner: Learner = Depends(current_learner),
                        session: Session = Depends(get_session)):
        body = await _json(request)
        out = process_sync(session, learner=learner, catalogue=catalogue, body=body, received_at=clock())
        session.commit()
        return out

    return app


def _decode_audio(value) -> bytes:
    import base64 as _b64
    if not isinstance(value, str) or not value:
        raise invalid("audio_b64 must be base64 text", "invalid_field")
    try:
        return _b64.b64decode(value, validate=True)
    except ValueError as exc:
        raise invalid("audio_b64 is not valid base64", "invalid_field") from exc


async def _json(request: Request) -> dict:
    try:
        body = await request.json()
    except ValueError as exc:
        raise invalid("body must be JSON") from exc
    if not isinstance(body, dict):
        raise invalid("body must be a JSON object")
    return body


def _review_json(r) -> dict:
    return {
        "event_id": r.event_id,
        "duplicate": r.duplicate,
        "course_id": r.course_id,
        "item_id": r.item_id,
        "due_at": r.due_at.isoformat(),
        "interval_days": r.interval_days,
        "state": r.state,
        "state_revision": r.state_revision,
        "scheduler_version": r.scheduler_version,
        "clock_skew": r.clock_skew,
    }
