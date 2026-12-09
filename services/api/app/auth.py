"""Token verification behind a small interface.

Development and test builds may verify HS256 tokens signed with DEV_AUTH_SECRET.
That path is refused in production. Production verification needs Azure Entra ID
(JWKS, issuer and audience), which is not provisioned yet, so it fails closed.
"""
from __future__ import annotations

from typing import Protocol

import jwt

from .config import Settings
from .errors import unauthenticated


class TokenVerifier(Protocol):
    def subject(self, token: str) -> str: ...


class DevHS256Verifier:
    """Development and tests only. Clearly labelled; never used in production."""

    def __init__(self, secret: str) -> None:
        self._secret = secret

    def subject(self, token: str) -> str:
        try:
            claims = jwt.decode(token, self._secret, algorithms=["HS256"], options={"require": ["sub", "exp"]})
        except jwt.PyJWTError as exc:
            raise unauthenticated() from exc
        return str(claims["sub"])


class UnconfiguredVerifier:
    def subject(self, token: str) -> str:  # pragma: no cover - guards production
        raise unauthenticated("production token verification is not configured")


def build_verifier(settings: Settings) -> TokenVerifier:
    if settings.app_env in {"development", "test"} and settings.dev_auth_secret:
        return DevHS256Verifier(settings.dev_auth_secret)
    return UnconfiguredVerifier()


def bearer(header: str | None) -> str:
    if not header or not header.lower().startswith("bearer "):
        raise unauthenticated()
    token = header[7:].strip()
    if not token:
        raise unauthenticated()
    return token
