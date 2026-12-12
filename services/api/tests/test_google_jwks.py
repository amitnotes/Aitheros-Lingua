"""Production token check for Google sign-in (ADR 0004). Uses a local RSA key, never a real account."""
import time

import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric import rsa

from app.auth import GOOGLE_ISSUERS, JwksVerifier

AUD = "test-client-id.apps.googleusercontent.com"


@pytest.fixture(scope="module")
def key():
    return rsa.generate_private_key(public_exponent=65537, key_size=2048)


def _token(key, **over):
    claims = {"sub": "google-user-1", "iss": GOOGLE_ISSUERS[0], "aud": AUD, "exp": int(time.time()) + 300}
    claims.update(over)
    return jwt.encode(claims, key, algorithm="RS256")


def _verifier(key):
    return JwksVerifier(jwks_url="unused", issuers=GOOGLE_ISSUERS, audience=AUD,
                        key_resolver=lambda _token: key.public_key())


def test_valid_google_style_token_returns_subject(key):
    assert _verifier(key).subject(_token(key)) == "google-user-1"


def test_wrong_audience_rejected(key):
    with pytest.raises(Exception) as exc:
        _verifier(key).subject(_token(key, aud="someone-else"))
    assert getattr(exc.value, "code", "") == "unauthenticated"


def test_wrong_issuer_rejected(key):
    with pytest.raises(Exception) as exc:
        _verifier(key).subject(_token(key, iss="https://evil.example"))
    assert getattr(exc.value, "code", "") == "unauthenticated"


def test_expired_token_rejected(key):
    with pytest.raises(Exception) as exc:
        _verifier(key).subject(_token(key, exp=int(time.time()) - 60))
    assert getattr(exc.value, "code", "") == "unauthenticated"
