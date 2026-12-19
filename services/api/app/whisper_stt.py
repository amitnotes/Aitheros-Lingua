"""Whisper speech-to-text adapter (M4). Transcription only.

Uses faster-whisper (MIT) as an OPTIONAL dependency. It is not in requirements.txt, so the
Azure image stays small. Install it only on a machine that runs the local test
(see scripts/whisper_smoke.py). The licence and version must be checked before pinning.
"""
from __future__ import annotations

import io
import tempfile


class WhisperTranscriber:
    mode = "live"

    def __init__(self, model_size: str = "small", device: str = "cpu", compute_type: str = "int8", _model=None):
        self.model_version = f"faster-whisper:{model_size}"
        if _model is not None:  # tests inject a fake model
            self._model = _model
            return
        try:
            from faster_whisper import WhisperModel  # optional import
        except ImportError as exc:
            raise RuntimeError("faster-whisper is not installed on this machine") from exc
        self._model = WhisperModel(model_size, device=device, compute_type=compute_type)

    def transcribe(self, audio: bytes, language: str) -> str:
        # faster-whisper reads a file path, so write the clip to a temp file and remove it.
        with tempfile.NamedTemporaryFile(suffix=".audio") as tmp:
            tmp.write(audio)
            tmp.flush()
            segments, _info = self._model.transcribe(tmp.name, language=language, beam_size=5)
            text = " ".join(seg.text.strip() for seg in segments).strip()
        return text
