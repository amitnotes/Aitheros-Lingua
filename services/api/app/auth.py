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


GOOGLE_ISSUERS = ("https://accounts.google.com", "accounts.google.com")
GOOGLE_JWKS_URL = "https://www.googleapis.com/oauth2/v3/certs"


class JwksVerifier:
    """Production verifier: RS256 ID tokens checked against the provider's public keys.

    Works with Google sign-in (ADR 0004). Issuer and audience come from settings, so the
    audience is the Google OAuth client ID. Keys are fetched and cached by PyJWT.
    """

    def __init__(self, *, jwks_url: str, issuers: tuple[str, ...], audience: str, key_resolver=None) -> None:
        self._issuers = issuers
        self._audience = audience
        self._client = None if key_resolver else jwt.PyJWKClient(jwks_url)
        self._resolver = key_resolver

    def _key(self, token: str):
        if self._resolver is not None:
            return self._resolver(token)
        return self._client.get_signing_key_from_jwt(token).key

    def subject(self, token: str) -> str:
        try:
            claims = jwt.decode(token, self._key(token), algorithms=["RS256"], audience=self._audience,
                                issuer=list(self._issuers), options={"require": ["sub", "exp", "iss", "aud"]})
        except jwt.PyJWTError as exc:
            raise unauthenticated() from exc
        return str(claims["sub"])


class UnconfiguredVerifier:
    def subject(self, token: str) -> str:  # pragma: no cover - guards production
        raise unauthenticated("production token verification is not configured")


def build_verifier(settings: Settings) -> TokenVerifier:
    if settings.app_env in {"development", "test"} and settings.dev_auth_secret:
        return DevHS256Verifier(settings.dev_auth_secret)
    if settings.app_env == "production" and settings.auth_audience and settings.auth_jwks_url:
        issuers = (settings.auth_issuer,) if settings.auth_issuer else GOOGLE_ISSUERS
        return JwksVerifier(jwks_url=settings.auth_jwks_url, issuers=issuers, audience=settings.auth_audience)
    return UnconfiguredVerifier()


def bearer(header: str | None) -> str:
    if not header or not header.lower().startswith("bearer "):
        raise unauthenticated()
    token = header[7:].strip()
    if not token:
        raise unauthenticated()
    return token
