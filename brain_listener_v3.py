import subprocess
import time
import os
import re
import json

# Configuration
DEVICE_SERIAL = "0C211FDF600070"
MAC_IP = "100.111.202.30"
MAC_USER = "leio"
MAC_KEY = "/root/.ssh/id_rsa_mac"
ADB_PATH = "/opt/homebrew/bin/adb"
REMOTE_DIR = "/storage/emulated/0/Android/data/com.lobster.app/cache/voice_records"
LOCAL_VOICE_PATH = "/root/.openclaw/workspace/incoming_voice.m4a"

# ETF Status Skill Path
ETF_STATUS_SCRIPT = "/root/.openclaw/workspace/skills/etf_status/scripts/etf_status.py"

def get_transcription(file_path):
    print(f"Transcribing {file_path}...")
    try:
        cmd = f"source ~/whisper_env/bin/activate && python3 -c \"from faster_whisper import WhisperModel; model = WhisperModel('small', device='cpu', compute_type='int8'); segments, _ = model.transcribe('{file_path}'); print(''.join([s.text for s in segments]))\""
        result = subprocess.check_output(cmd, shell=True, executable="/bin/bash").decode('utf-8').strip()
        return result
    except Exception as e:
        print(f"Transcription error: {e}")
        return "Recognition Error"

def get_etf_status():
    """调用 etf_status skill 获取 ETF 数据"""
    try:
        result = subprocess.check_output(
            ["python3", ETF_STATUS_SCRIPT],
            cwd="/root/.openclaw/workspace/skills/etf_status"
        ).decode('utf-8').strip()
        return json.loads(result)
    except Exception as e:
        print(f"ETF status error: {e}")
        return {"success": False, "error": str(e)}

def detect_intent(text):
    """检测用户意图"""
    text_lower = text.lower()
    
    # ETF 相关关键词
    etf_keywords = ["etf", "套利", "机会", "折价", "溢价", "监控", "行情", "查询机会"]
    
    for kw in etf_keywords:
        if kw in text_lower:
            return "query_etf"
    
    return None

def format_etf_response(etf_data):
    """格式化 ETF 数据为用户友好的文本"""
    if not etf_data.get("success"):
        return etf_data.get("summary", "暂无 ETF 监控数据")
    
    lines = [f"📊 ETF 监控状态 ({etf_data['timestamp']})"]
    lines.append("")
    
    if etf_data.get("top_opportunities"):
        lines.append("🔥 当前机会（按溢价排序）：")
        for opp in etf_data["top_opportunities"]:
            tag = " ⚠️" if opp["is_stale"] else ""
            lines.append(f"• {opp['name']}: {opp['diff_pct']}{tag}")
    
    if etf_data.get("alerts"):
        lines.append("")
        lines.append("⚠️ 预警：")
        for alert in etf_data["alerts"]:
            lines.append(f"  {alert}")
    
    lines.append("")
    lines.append(f"📈 {etf_data['summary']}")
    
    return "\n".join(lines)

def send_intent(text, etf_json=None):
    """发送意图到手机"""
    print(f"Sending intent: {text}")
    
    # 如果有 ETF JSON 数据，将其编码到 intent 中
    if etf_json:
        intent_data = {
            "type": "etf_status",
            "transcript": text,
            "data": etf_json
        }
        json_str = json.dumps(intent_data, ensure_ascii=False)
        # 使用 base64 编码避免特殊字符问题
        import base64
        json_b64 = base64.b64encode(json_str.encode('utf-8')).decode('ascii')
        cmd = f"ssh -i {MAC_KEY} {MAC_USER}@{MAC_IP} \"{ADB_PATH} -s {DEVICE_SERIAL} shell am start -n com.lobster.app/.MainActivity --es transcript '{text}' --es etf_data '{json_b64}'\""
    else:
        safe_text = text.replace("'", "\\'").replace('"', '\\"')
        cmd = f"ssh -i {MAC_KEY} {MAC_USER}@{MAC_IP} \"{ADB_PATH} -s {DEVICE_SERIAL} shell am start -n com.lobster.app/.MainActivity --es transcript '{safe_text}'\""
    
    subprocess.run(cmd, shell=True)

def poll_files():
    print("Brain Listener V3 (Polling Mode + ETF Integration) started.")
    last_file = None
    
    # Initial sync
    cmd = f"ssh -i {MAC_KEY} {MAC_USER}@{MAC_IP} \"{ADB_PATH} -s {DEVICE_SERIAL} shell ls {REMOTE_DIR} | tail -n 1\""
    try:
        last_file = subprocess.check_output(cmd, shell=True).decode('utf-8').strip()
    except:
        pass

    while True:
        try:
            cmd = f"ssh -i {MAC_KEY} {MAC_USER}@{MAC_IP} \"{ADB_PATH} -s {DEVICE_SERIAL} shell ls {REMOTE_DIR} | tail -n 1\""
            current_file = subprocess.check_output(cmd, shell=True).decode('utf-8').strip()
            
            if current_file and current_file != last_file:
                print(f"New recording detected: {current_file}")
                # Wait for file to stabilize
                time.sleep(0.5) 
                remote_path = f"{REMOTE_DIR}/{current_file}"
                pull_cmd = f"ssh -i {MAC_KEY} {MAC_USER}@{MAC_IP} \"{ADB_PATH} -s {DEVICE_SERIAL} pull {remote_path} /tmp/incoming.m4a\" && scp -i {MAC_KEY} {MAC_USER}@{MAC_IP}:/tmp/incoming.m4a {LOCAL_VOICE_PATH}"
                subprocess.run(pull_cmd, shell=True)
                
                transcript = get_transcription(LOCAL_VOICE_PATH)
                print(f"Transcript: {transcript}")
                
                # 检测意图
                intent = detect_intent(transcript)
                
                if intent == "query_etf":
                    # 调用 etf_status skill
                    etf_data = get_etf_status()
                    response_text = format_etf_response(etf_data)
                    send_intent(f"龙虾识别结果：{transcript}\n\n{response_text}", etf_json=etf_data)
                else:
                    send_intent(f"龙虾识别结果：{transcript}")
                
                last_file = current_file
                
        except Exception as e:
            print(f"Polling error: {e}")
            time.sleep(5)
            
        time.sleep(1)

if __name__ == "__main__":
    poll_files()
