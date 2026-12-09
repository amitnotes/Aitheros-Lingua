import base64
import json
from pathlib import Path

from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey

from app import packs

FIXTURE = Path(__file__).resolve().parents[3] / "content" / "fixtures" / "master_french_demo_pack.json"


def test_sign_then_verify_round_trip():
    key = Ed25519PrivateKey.generate()
    m = packs.load_demo_manifest(FIXTURE)
    signed = packs.sign(m, key)
    assert packs.verify(signed.manifest_bytes, signed.signature_b64, key.public_key())


def test_tampered_manifest_fails_verification():
    key = Ed25519PrivateKey.generate()
    signed = packs.sign(packs.load_demo_manifest(FIXTURE), key)
    tampered = json.loads(signed.manifest_bytes)
    tampered["counts"]["lemmas"] = 9999
    assert not packs.verify(packs.canonical(tampered), signed.signature_b64, key.public_key())


def test_wrong_key_fails_verification():
    signed = packs.sign(packs.load_demo_manifest(FIXTURE), Ed25519PrivateKey.generate())
    other = Ed25519PrivateKey.generate().public_key()
    assert not packs.verify(signed.manifest_bytes, signed.signature_b64, other)


def test_manifest_is_demo_and_counts_match_fixture():
    m = packs.load_demo_manifest(FIXTURE)
    assert m["status"] == "DEMO"
    assert m["counts"] == {"lemmas": 30, "sentences": 30, "grammar": 3, "listening": 3, "exercises": 8}
    assert len(m["item_ids"]) == 60


def test_garbage_signature_is_rejected_not_raised():
    key = Ed25519PrivateKey.generate().public_key()
    assert not packs.verify(b"{}", base64.b64encode(b"short").decode(), key)
    assert not packs.verify(b"{}", "%%%not-base64", key)
