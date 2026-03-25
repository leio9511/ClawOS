# ClawOS Phase 9: Direct Brain-Link (WebSocket)

## 🎯 Goal
Eliminate runtime dependency on MacBook/ADB by connecting the LobsterApp directly to the Singapore OpenClaw Gateway via WebSocket over Tailscale.

## 📅 Agile SDLC Plan

| Milestone | Task | Success Definition | QA Verification |
| :--- | :--- | :--- | :--- |
| **M1: Network Foundation** | Add Tailscale-safe network permissions & WS library to LobsterApp. | App builds with OkHttp/WS dependency. | Inspect `AndroidManifest.xml` and `build.gradle`. |
| **M2: Auth & Handshake** | Implement Gateway Token authentication in WS header. | App establishes a stable WS connection to port 18789. | Verify "Connected" state in Gateway logs/App UI. |
| **M3: Message Protocol** | Implement OpenClaw JSON message schema (Send/Receive). | App can send a "ping" and receive a response from the Brain. | `uiautomator` captures "pong" or response card on screen. |
| **M4: Voice-over-WS** | Pipe recorded audio Base64/Binary via WS instead of ADB pull. | Transcription completes without ADB involvement. | End-to-end voice test with MacBook disconnected. |
| **M5: Kill-Proof Tunnel** | Move WS connection to Foreground Service (MainService.kt). | WS stays alive when App is in background/Home screen. | Background task remains active after 10 mins of idle. |

## 🏗️ Project Kanban

- [ ] **M1: Network Foundation** (Priority: High)
- [ ] **M2: Auth & Handshake**
- [ ] **M3: Message Protocol**
- [ ] **M4: Voice-over-WS**
- [ ] **M5: Kill-Proof Tunnel**

---
*Status: Planning Complete. Ready to execute M1.*
