import subprocess
import time
import os
import re

# Configuration
DEVICE_SERIAL = "0C211FDF600070"  # Pixel 6 serial
MAC_IP = "100.111.202.30"
MAC_USER = "leio"
MAC_KEY = "/root/.ssh/id_rsa_mac"
ADB_PATH = "/opt/homebrew/bin/adb"
VOICE_DIR = "/storage/emulated/0/Android/data/com.lobster.app/files/voice_records" # Adjusted path based on subagent report
LOCAL_VOICE_PATH = "/root/.openclaw/workspace/incoming_voice.m4a"

def get_transcription(file_path):
    print(f"Transcribing {file_path}...")
    try:
        # Use the existing whisper_env
        cmd = f"source ~/whisper_env/bin/activate && python3 -c \"from faster_whisper import WhisperModel; model = WhisperModel('small', device='cpu', compute_type='int8'); segments, _ = model.transcribe('{file_path}'); print(''.join([s.text for s in segments]))\""
        result = subprocess.check_output(cmd, shell=True, executable="/bin/bash").decode('utf-8').strip()
        return result
    except Exception as e:
        print(f"Transcription error: {e}")
        return "Recognition Error"

def send_broadcast(text):
    print(f"Sending broadcast: {text}")
    cmd = f"ssh -i {MAC_KEY} {MAC_USER}@{MAC_IP} \"{ADB_PATH} -s {DEVICE_SERIAL} shell am broadcast -a com.lobster.app.SHOW_CARD --es transcript '{text}'\""
    subprocess.run(cmd, shell=True)

def listen():
    print("Brain Listener started. Monitoring logcat for [VOICE_RECORD_COMPLETE]...")
    logcat_cmd = f"ssh -i {MAC_KEY} {MAC_USER}@{MAC_IP} \"{ADB_PATH} -s {DEVICE_SERIAL} shell logcat -v raw -T 1 VoiceRecorder:D *:S\""
    process = subprocess.Popen(logcat_cmd, shell=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)

    while True:
        line = process.stdout.readline().decode('utf-8')
        if not line:
            break
        
        if "[VOICE_RECORD_COMPLETE]" in line:
            print(f"New recording detected: {line.strip()}")
            match = re.search(r"file=(.+?) ", line)
            if match:
                remote_path = match.group(1)
                print(f"Pulling file from {remote_path}...")
                pull_cmd = f"ssh -i {MAC_KEY} {MAC_USER}@{MAC_IP} \"{ADB_PATH} -s {DEVICE_SERIAL} pull {remote_path} /tmp/incoming.m4a\" && scp -i {MAC_KEY} {MAC_USER}@{MAC_IP}:/tmp/incoming.m4a {LOCAL_VOICE_PATH}"
                subprocess.run(pull_cmd, shell=True)
                
                transcript = get_transcription(LOCAL_VOICE_PATH)
                send_broadcast(transcript)

if __name__ == "__main__":
    listen()
