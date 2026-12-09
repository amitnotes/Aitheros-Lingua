"""Signed content-pack manifests (Ed25519). Verified against a pinned public key.

The server only serves packs whose signature verifies, and the mobile app is expected to
do the same before atomic activation (TECHNICAL_SPEC: offline and sync).
"""
from __future__ import annotations

import base64
import hashlib
import json
from dataclasses import dataclass
from pathlib import Path

from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey, Ed25519PublicKey


@dataclass(frozen=True)
class SignedPack:
    manifest: dict
    manifest_bytes: bytes
    sha256: str
    signature_b64: str


def canonical(manifest: dict) -> bytes:
    return json.dumps(manifest, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode("utf-8")


def sign(manifest: dict, private_key: Ed25519PrivateKey) -> SignedPack:
    data = canonical(manifest)
    sig = private_key.sign(data)
    return SignedPack(
        manifest=manifest,
        manifest_bytes=data,
        sha256=hashlib.sha256(data).hexdigest(),
        signature_b64=base64.b64encode(sig).decode("ascii"),
    )


def verify(manifest_bytes: bytes, signature_b64: str, public_key: Ed25519PublicKey) -> bool:
    try:
        public_key.verify(base64.b64decode(signature_b64), manifest_bytes)
        return True
    except (InvalidSignature, ValueError):
        return False


def load_demo_manifest(fixture_path: Path) -> dict:
    """Builds the publishable manifest from the DEMO fixture. Status stays DEMO."""
    raw = json.loads(fixture_path.read_text(encoding="utf-8"))
    meta = raw["manifest"]
    counts = {k: len(raw[k]) for k in ("lemmas", "sentences", "grammar", "listening", "exercises")}
    item_ids = sorted([x["id"] for x in raw["lemmas"]] + [x["id"] for x in raw["sentences"]])
    return {
        "course_id": meta["course_id"],
        "version": meta["version"],
        "schema": meta["schema"],
        "target_locale": meta["target_locale"],
        "explanation_locale": meta["explanation_locale"],
        "status": meta["status"],
        "counts": counts,
        "item_ids": item_ids,
        "min_app_version": "0.1.0",
        "revoked_ids": [],
    }
