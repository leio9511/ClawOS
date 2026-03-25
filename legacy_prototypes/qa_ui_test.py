import subprocess
import xml.etree.ElementTree as ET
import time
import os

ADB_HOST = "100.111.202.30"
DUMP_FILE = "/sdcard/view_dump.xml"
LOCAL_DUMP = "view_dump.xml"

def run_adb(args):
    cmd = ["adb", "-H", ADB_HOST] + args
    res = subprocess.run(cmd, capture_output=True, text=True)
    return res

def get_screen_content():
    """使用 uiautomator dump 抓取当前界面 XML 树"""
    run_adb(["shell", "uiautomator", "dump", DUMP_FILE])
    run_adb(["pull", DUMP_FILE, LOCAL_DUMP])
    
    if not os.path.exists(LOCAL_DUMP):
        return None
        
    with open(LOCAL_DUMP, 'r', encoding='utf-8') as f:
        return f.read()

def find_text_in_ui(target_text):
    """在 XML 中查找是否存在目标文本"""
    xml_content = get_screen_content()
    if not xml_content:
        return False
    
    # 简单的字符串匹配即可，uiautomator 的 text 属性会包含在里面
    return target_text in xml_content

def test_message_roundtrip(test_input, expected_reply_fragment):
    print(f"[*] QA Test: Sending text '{test_input}'...")
    
    # 1. 模拟点击输入框并输入 (此处简化为直接 logcat 注入或手动发送后的检查)
    # 目前我们通过检查界面上是否出现了预期的回复来验证
    
    print(f"[*] Waiting for reply containing '{expected_reply_fragment}'...")
    max_retries = 5
    for i in range(max_retries):
        time.sleep(2)
        if find_text_in_ui(expected_reply_fragment):
            print(f"[+] QA SUCCESS: Found '{expected_reply_fragment}' on screen!")
            return True
        print(f"[-] Attempt {i+1}: Not found yet...")
        
    print("[!] QA FAILURE: Reply not found on screen.")
    return False

if __name__ == "__main__":
    # 示例测试：检查界面上是否有我们之前发送的测试消息
    test_message_roundtrip("自动化测试", "主脑回复功能已就绪")
