import subprocess
def probe_video(path):
    try:
        # 提取第1秒的画面作为缩略图
        subprocess.run(['ffmpeg', '-y', '-i', path, '-ss', '00:00:01.000', '-vframes', '1', '/tmp/video_thumb.jpg'], check=True, capture_output=True)
        return 'Thumbnail extracted'
    except Exception as e:
        return str(e)

