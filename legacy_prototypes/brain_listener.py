from faster_whisper import WhisperModel
import os
import subprocess
import re
import hashlib
import datetime

# --- Configuration ---
LOG_TAG = "[VOICE_RECORD_COMPLETE]"
TEXT_TAG = "[TEXT_MESSAGE_SENT]"
LOCAL_STORAGE = os.path.expanduser("~/.openclaw/workspace/recordings")
ADB_HOST = "100.111.202.30"
os.makedirs(LOCAL_STORAGE, exist_ok=True)

# Load model once
print("[*] Loading Whisper model...")
model = WhisperModel("base", device="cpu", compute_type="int8")

def get_md5(file_path):
    hash_md5 = hashlib.md5()
    with open(file_path, "rb") as f:
        for chunk in iter(lambda: f.read(4096), b""):
            hash_md5.update(chunk)
    return hash_md5.hexdigest()

SERIAL = "0C211FDF600070"

def send_to_phone(text):
    print(f"[*] Sending to phone: {text}")
    safe_text = text.replace("'", "'\\''")
    cmd = [
        "adb", "-H", ADB_HOST, "-s", SERIAL, "shell", "am", "broadcast", 
        "-a", "com.lobster.app.SHOW_CARD", 
        "--es", text, f"'{safe_text}'",
        "--receiver-include-background",
        "com.lobster.app/.CardReceiver"
    ]
    subprocess.run(cmd)

def process_log_line(line):
    # ... (rest of the code needs to use SERIAL too)

def process_command(msg):
    """Call OpenClaw agent for true AI intelligence"""
    msg_lower = msg.lower()
    
    # Quick static commands
    if any(k in msg_lower for k in ["etf", "基金", "套利", "溢价"]):
        return "📈 ETF监控：系统正在跟踪11只QDII基金（日经、纳指、标普等），溢价数据每分钟刷新。详细数据请查看Telegram主会话。"
    
    print(f"[*] Asking AI for: {msg}")
    try:
        # Call openclaw agent command to get LLM response
        # Using --deliver false since we handle delivery via ADB
        res = subprocess.run(
            ["openclaw", "agent", "--message", msg],
            capture_output=True, text=True, timeout=30
        )
        if res.returncode == 0:
            # Simple extraction from command output - might need refinement based on exact CLI output format
            ai_reply = res.stdout.strip()
            # Clean up OpenClaw CLI noise if any
            if "Thinking..." in ai_reply:
                ai_reply = ai_reply.split("Thinking...")[-1].strip()
            return ai_reply
        else:
            return f"🧠 主脑思考超时，请重试。 (Error: {res.stderr[:50]})"
    except Exception as e:
        return f"🧠 主脑连接异常: {str(e)}"

def process_log_line(line):
    if LOG_TAG in line:
        print(f"[*] Voice detected: {line.strip()}")
        file_match = re.search(r"file=([^\s]+)", line)
        md5_match = re.search(r"md5=([^\s]+)", line)
        
        if file_match and md5_match:
            remote_path = file_match.group(1)
            expected_md5 = md5_match.group(1)
            local_path = os.path.join(LOCAL_STORAGE, os.path.basename(remote_path))
            
            print(f"[*] Pulling {remote_path}...")
            subprocess.run(["adb", "-H", ADB_HOST, "pull", remote_path, local_path])
            
            if os.path.exists(local_path) and get_md5(local_path) == expected_md5:
                print(f"[+] MD5 OK. Transcribing...")
                segments, _ = model.transcribe(local_path, beam_size=5)
                text = "".join([s.text for s in segments]).strip()
                print(f"[!] Voice: {text}")
                # Process and reply
                reply = process_command(text)
                send_to_phone(f"🎤 语音识别：{text}\n\n{reply}")

    elif TEXT_TAG in line:
        print(f"[*] Text detected: {line.strip()}")
        text_match = re.search(r"text=(.*)", line)
        if text_match:
            user_text = text_match.group(1).strip()
            print(f"[!] Text: {user_text}")
            # Process and reply
            reply = process_command(user_text)
            send_to_phone(reply)

def start_listening():
    print(f"[*] Starting Lobster Brain on {ADB_HOST} (Serial: {SERIAL})...")
    subprocess.run(["adb", "-H", ADB_HOST, "-s", SERIAL, "logcat", "-c"])
    process = subprocess.Popen(
        ["adb", "-H", ADB_HOST, "-s", SERIAL, "logcat", "-s", "VoiceRecorder:D", "MainActivity:D"], 
        stdout=subprocess.PIPE, 
        text=True
    )
    try:
        for line in process.stdout:
            process_log_line(line)
    except Exception as e:
        print(f"[!] Error: {e}")
    finally:
        process.terminate()

if __name__ == "__main__":
    start_listening()
