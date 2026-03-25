import sys
import os
import subprocess

# 使用虚拟环境中的 Python
WHISPER_PYTHON = "/root/whisper_env/bin/python3"

def transcribe_local(audio_path):
    if not os.path.exists(audio_path):
        return f"Error: File {audio_path} not found"
    
    # 1. 转换格式为 wav (Faster-Whisper 最稳定的输入格式)
    wav_path = "/tmp/whisper_temp.wav"
    try:
        subprocess.run(["ffmpeg", "-y", "-i", audio_path, "-ar", "16000", "-ac", "1", wav_path], 
                       check=True, capture_output=True)
    except Exception as e:
        return f"FFmpeg Error: {str(e)}"

    # 2. 调用 Faster-Whisper 执行识别
    # 使用 small 模型确保平衡精度与速度
    script = f"""
from faster_whisper import WhisperModel
model_size = "small"
model = WhisperModel(model_size, device="cpu", compute_type="int8")
segments, info = model.transcribe("{wav_path}", beam_size=5)
print(" ".join([segment.text for segment in segments]))
"""
    try:
        result = subprocess.run([WHISPER_PYTHON, "-c", script], check=True, capture_output=True, text=True)
        return result.stdout.strip()
    except Exception as e:
        return f"Whisper Error: {str(e)}"
    finally:
        if os.path.exists(wav_path):
            os.remove(wav_path)

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python3 local_asr.py <audio_path>")
    else:
        print(transcribe_local(sys.argv[1]))
