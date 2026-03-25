import subprocess
import os
import sys

def process_video_report(video_path):
    output_dir = "/tmp/video_analysis"
    if not os.path.exists(output_dir):
        os.makedirs(output_dir)
    
    # 1. 提取音频用于本地识别
    audio_path = os.path.join(output_dir, "audio.wav")
    print(f"[*] 正在提取音频: {audio_path}")
    subprocess.run(["ffmpeg", "-y", "-i", video_path, "-ar", "16000", "-ac", "1", audio_path], 
                   check=True, capture_output=True)
    
    # 2. 高频抽帧 (每秒1帧，适合分析快速滑动的APP录屏)
    frames_pattern = os.path.join(output_dir, "frame_%03d.jpg")
    print(f"[*] 正在提取关键帧: {frames_pattern}")
    subprocess.run(["ffmpeg", "-y", "-i", video_path, "-vf", "fps=1", "-q:v", "2", frames_pattern], 
                   check=True, capture_output=True)
    
    # 3. 统计帧数
    frames = [f for f in os.listdir(output_dir) if f.endswith(".jpg")]
    print(f"[*] 提取完成。共计音频 1 份，关键帧 {len(frames)} 张。")
    return output_dir, audio_path, sorted(frames)

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python3 video_analyzer.py <video_path>")
    else:
        process_video_report(sys.argv[1])
