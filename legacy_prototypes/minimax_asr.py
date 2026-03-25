import requests
import sys
import os

# MiniMax Config from User's openclaw.json
API_KEY = "sk-api-HywU-C1TaQ8FXSCH8TrzKuZ9PHWo8yxZyRq1LN4_4EP7wOWZZRRAkdX7ZlnjfkFeSHc93H7-cqZjHIgYDTomvH8KiVVJr2_-GOBbVXsqRzvpeJH22IRZ0zg"
URL = "https://api.minimax.io/v1/audio_transcription"

def transcribe(audio_path):
    if not os.path.exists(audio_path):
        return f"Error: File {audio_path} not found"
    
    headers = {
        "Authorization": f"Bearer {API_KEY}"
    }
    
    # payload for ASR
    # MiniMax ASR usually requires model name
    data = {
        "model": "asr-01"
    }
    
    try:
        with open(audio_path, "rb") as f:
            files = {
                "file": f
            }
            response = requests.post(URL, headers=headers, data=data, files=files, timeout=30)
            
        if response.status_code == 200:
            result = response.json()
            return result.get("text", "No text found in response")
        else:
            return f"Error: API returned {response.status_code} - {response.text}"
    except Exception as e:
        return f"Exception: {str(e)}"

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python3 minimax_asr.py <audio_path>")
    else:
        print(transcribe(sys.argv[1]))
