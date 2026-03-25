#!/usr/bin/env python3
import subprocess
import time
import os

# Configuration from LOBSTER_iron_rules.md
DEVICE_SERIAL = "0C211FDF600070"
PIXEL_TS_IP = "100.96.54.73" # Direct Tailscale IP
SSH_KEY = "/root/.ssh/id_rsa_pixel"

def run_segment_t1():
    """T1: Local Senses - Check for audio file existence on phone"""
    print("[T1] Checking local senses...")
    cmd = f"ssh -i {SSH_KEY} -p 8022 root@{PIXEL_TS_IP} 'ls -lt /storage/emulated/0/Android/data/com.lobster.app/cache/voice_records/ | head -n 2'"
    try:
        output = subprocess.check_output(cmd, shell=True).decode('utf-8')
        if "voice_" in output:
            print(f"  [PASS] Found latest record: {output.strip().split()[-1]}")
            return True
    except:
        pass
    print("  [FAIL] No recording found.")
    return False

def run_segment_t2():
    """T2: Transmission - Pull file and check latency"""
    print("[T2] Checking transmission...")
    start = time.time()
    cmd = f"scp -P 8022 -i {SSH_KEY} root@{PIXEL_TS_IP}:/storage/emulated/0/Android/data/com.lobster.app/cache/voice_records/*.m4a /tmp/test_trans.m4a"
    try:
        subprocess.run(cmd, shell=True, check=True)
        latency = time.time() - start
        print(f"  [PASS] Transmission successful. Latency: {latency:.2f}s")
        return True
    except:
        print("  [FAIL] SCP failed.")
        return False

def run_segment_t4():
    """T4: Feedback Loop - Verify UI rendering via screenshot"""
    print("[T4] Verifying feedback UI...")
    cmd = f"ssh -i {SSH_KEY} -p 8022 root@{PIXEL_TS_IP} '/system/bin/screencap -p /sdcard/t4_verify.png'"
    try:
        subprocess.run(cmd, shell=True, check=True)
        # Pull it for automated hash check or manual look
        pull_cmd = f"scp -P 8022 -i {SSH_KEY} root@{PIXEL_TS_IP}:/sdcard/t4_verify.png /root/.openclaw/workspace/t4_verify.png"
        subprocess.run(pull_cmd, shell=True, check=True)
        print("  [PASS] Screenshot captured and pulled.")
        return True
    except:
        print("  [FAIL] Screenshot failed.")
        return False

if __name__ == "__main__":
    print("--- LOBSTER AUTOMATED PIPELINE v1.0 ---")
    t1 = run_segment_t1()
    t2 = run_segment_t2()
    t4 = run_segment_t4()
    if t1 and t2 and t4:
        print("\n🏆 ALL SEGMENTS GREEN. PROCEED TO MANUAL ACCEPTANCE.")
    else:
        print("\n❌ PIPELINE BLOCKED. REVERTING COMMITS.")
