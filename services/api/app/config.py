"""Settings from environment. Production defaults fail closed.

Feature flags default to OFF (CLAUDE.md, TECHNICAL_SPEC). Nothing here calls a paid service.
"""
from __future__ import annotations

import os
from dataclasses import dataclass, field
from pathlib import Path

# The fixture lives in services/api/content (container and local) or at the repo root.
# Resolve it without assuming a fixed folder depth, which broke inside the container.
_FIXTURE_NAME = Path("content") / "fixtures" / "master_french_demo_pack.json"
_CANDIDATES = [Path(__file__).resolve().parents[1] / _FIXTURE_NAME,
               Path(__file__).resolve().parents[2] / _FIXTURE_NAME]
DEFAULT_FIXTURE = next((p for p in _CANDIDATES if p.exists()), _CANDIDATES[0])


def _flags_from_env() -> dict[str, bool]:
    flags = {
        "coach_live": False,
        "transcription_live": False,
        "pronunciation_live": False,
        "billing_live": False,
        "sound_lab": False,
        "offline_audio": False,
    }
    for name in flags:
        raw = os.environ.get(f"FEATURE_{name.upper()}")
        if raw is not None:
            flags[name] = raw.strip().lower() in {"1", "true", "yes", "on"}
    return flags


@dataclass(frozen=True)
class Settings:
    app_env: str = "production"  # production | development | test
    database_url: str = "sqlite:///./dev.db"
    fixture_path: Path = DEFAULT_FIXTURE
    # Dev-only symmetric token secret. Refused unless app_env is development or test.
    dev_auth_secret: str | None = None
    # Production verifier settings (Azure Entra ID). Not wired in M2; startup fails closed without them.
    auth_issuer: str | None = None
    auth_audience: str | None = None
    auth_jwks_url: str | None = None
    # Ed25519 public key (base64) pinned in the app; packs are signed with the matching private key.
    pack_public_key_b64: str | None = None
    # AI tutor (M4). Key is server-only. A monthly call limit of 0 keeps the tutor off.
    anthropic_api_key: str | None = None
    tutor_model: str = "claude-haiku-5-5"
    tutor_monthly_call_limit: int = 0
    feature_flags: dict[str, bool] = field(default_factory=lambda: {
        "coach_live": False,
        "transcription_live": False,
        "pronunciation_live": False,
        "billing_live": False,
        "sound_lab": False,
        "offline_audio": False,
    })

    @staticmethod
    def from_env() -> "Settings":
        env = os.environ.get("APP_ENV", "production")
        return Settings(
            app_env=env,
            database_url=os.environ.get("DATABASE_URL", "sqlite:///./dev.db"),
            fixture_path=Path(os.environ.get("CONTENT_FIXTURE", str(DEFAULT_FIXTURE))),
            dev_auth_secret=os.environ.get("DEV_AUTH_SECRET"),
            auth_issuer=os.environ.get("AUTH_ISSUER"),
            auth_audience=os.environ.get("AUTH_AUDIENCE"),
            auth_jwks_url=os.environ.get("AUTH_JWKS_URL"),
            pack_public_key_b64=os.environ.get("PACK_PUBLIC_KEY_B64"),
            anthropic_api_key=os.environ.get("ANTHROPIC_API_KEY"),
            tutor_model=os.environ.get("TUTOR_MODEL", "claude-haiku-5-5"),
            tutor_monthly_call_limit=int(os.environ.get("TUTOR_MONTHLY_CALL_LIMIT", "0")),
            feature_flags=_flags_from_env(),
        )

    def validate(self) -> None:
        if self.app_env not in {"production", "development", "test"}:
            raise ValueError(f"unknown APP_ENV {self.app_env!r}")
        if self.app_env == "production":
            if self.dev_auth_secret:
                raise ValueError("DEV_AUTH_SECRET must not be set in production")
            if not (self.auth_issuer and self.auth_audience and self.auth_jwks_url):
                raise ValueError("production requires AUTH_ISSUER, AUTH_AUDIENCE and AUTH_JWKS_URL (fail closed)")
