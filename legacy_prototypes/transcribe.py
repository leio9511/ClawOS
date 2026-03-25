from faster_whisper import WhisperModel
import os
import sys

def transcribe(audio_path):
    model_size = "base"
    # Run on CPU for compatibility
    model = WhisperModel(model_size, device="cpu", compute_type="int8")
    
    print(f"[*] Transcribing {audio_path}...")
    segments, info = model.transcribe(audio_path, beam_size=5)
    
    full_text = ""
    for segment in segments:
        print(f"[%.2fs -> %.2fs] %s" % (segment.start, segment.end, segment.text))
        full_text += segment.text
        
    return full_text.strip()

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python3 transcribe.py <audio_path>")
        sys.exit(1)
        
    text = transcribe(sys.argv[1])
    print(f"\n[RESULT] {text}")
