from types import SimpleNamespace

import pytest

from app.whisper_stt import WhisperTranscriber


class FakeModel:
    def __init__(self):
        self.calls = []

    def transcribe(self, path, language, beam_size):
        with open(path, "rb") as f:
            self.calls.append((f.read(), language, beam_size))
        segs = [SimpleNamespace(text=" je suis "), SimpleNamespace(text="fatigué. ")]
        return iter(segs), None


def test_transcript_is_joined_and_trimmed():
    model = FakeModel()
    stt = WhisperTranscriber(_model=model)
    assert stt.transcribe(b"RIFF", "fr") == "je suis fatigué."
    assert model.calls == [(b"RIFF", "fr", 5)]


def test_model_version_and_mode_are_labelled():
    stt = WhisperTranscriber(model_size="small", _model=FakeModel())
    assert stt.model_version == "faster-whisper:small"
    assert stt.mode == "live"


def test_missing_package_is_a_clear_error(monkeypatch):
    import builtins
    real_import = builtins.__import__

    def fake_import(name, *args, **kwargs):
        if name == "faster_whisper":
            raise ImportError("no")
        return real_import(name, *args, **kwargs)

    monkeypatch.setattr(builtins, "__import__", fake_import)
    with pytest.raises(RuntimeError, match="not installed"):
        WhisperTranscriber()
