"""Speech-to-text gateway (M4). Transcription only: it never produces a pronunciation score.

The endpoint is off unless the transcription_live flag is on and a provider is set. The
default provider is none, so nothing runs until a Whisper adapter is chosen and tested.
"""
from __future__ import annotations

from typing import Protocol

from .errors import ApiError

MAX_AUDIO_BYTES = 2_000_000  # about 60 seconds of compressed speech; clips are not stored


class Transcriber(Protocol):
    mode: str  # "live" or "demo"
    model_version: str

    def transcribe(self, audio: bytes, language: str) -> str: ...


def clean_audio(audio: bytes) -> bytes:
    if not audio:
        raise ApiError(400, "invalid_field", "audio is empty", False)
    if len(audio) > MAX_AUDIO_BYTES:
        raise ApiError(413, "audio_too_large", "the recording is too long", False)
    return audio
