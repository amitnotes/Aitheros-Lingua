"""Local test on a Mac: transcribe one French audio file with Whisper.

Usage (after `pip install faster-whisper`):
    python scripts/whisper_smoke.py path/to/clip.wav small
Prints the transcript only. It does not score pronunciation.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from app.whisper_stt import WhisperTranscriber  # noqa: E402

if __name__ == "__main__":
    clip = Path(sys.argv[1]).read_bytes()
    size = sys.argv[2] if len(sys.argv) > 2 else "small"
    stt = WhisperTranscriber(model_size=size)
    print(stt.model_version, "|", stt.transcribe(clip, "fr"))
