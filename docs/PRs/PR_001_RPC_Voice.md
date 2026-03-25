# PR-001: Fix WebSocket RPC Protocol and Voice Button State Machine

## Goal
Ensure `BrainLink.kt` sends strictly compliant RPC JSON payloads and fix the `VoiceRecorder` UI state machine without breaking existing UI component types.

## Scope
- `app/src/main/java/com/lobster/app/BrainLink.kt`
- `app/src/main/java/com/lobster/app/MainActivity.kt`

## Contracts
- The WebSocket payload must follow: `{"type":"req","id":"<uuid>","method":"chat.send","params":{"idempotencyKey":"<uuid>","sessionKey":"main","message":"<text>"}}`.

## Acceptance Criteria (AC)
1. Text messages are sent using the exact RPC JSON structure.
2. Clicking the record button correctly toggles the voice recording state (start/stop) and sends the audio file to the API.
3. The app compiles successfully (`./gradlew assembleDebug`) with zero `ClassCastException` on startup.

## Anti-Patterns (尸检报告/避坑指南)
- **DO NOT** change `voiceButton` or `sendButton` declarations in `MainActivity.kt` from `ImageButton` to `Button`. This will cause a `ClassCastException` because the XML layout explicitly defines them as `ImageButton`.
- **DO NOT** remove the `TextWatcher` that handles the visibility toggle between the send and record buttons.
