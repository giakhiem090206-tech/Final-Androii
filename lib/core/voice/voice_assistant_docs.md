# Voice Assistant & Assistant Integration (F18)

## Overview
"Final APP" supports voice input through the `VoiceInputService` combined with the advanced `VietnameseMoneyParser` supporting both Vietnamese (`vi-VN`) and English (`en-US`) financial expressions, relative dates, intent detection, and category auto-suggestion via the P5 suggester.

## Home Screen Shortcut & App Intents Integration

### 1. Android Home Screen Shortcut (Launcher Shortcut)
To enable users to quickly invoke voice logging directly from their Android Home Screen:
- Long press the app icon on the home screen.
- Select the **"Quick Voice Log"** shortcut action.
- This immediately launches `VoiceInputService` to capture speech (e.g. *"Ăn phở 50k"*), parses it via `VietnameseMoneyParser`, and displays the `VoiceTransactionConfirmModal`.

### 2. Google Assistant / Siri / App Intents Integration
- **Android App Actions / Shortcuts (`shortcuts.xml`)**:
  - Register custom App Actions intent `ACTION_VOICE_TRANSACTION` mapping phrases like *"Log expense with Final APP"* or *"Add transaction..."*.
- **iOS Siri Shortcuts / App Intents**:
  - Implement `@AppIntent` conforming to `AppIntent` protocol invoking the voice input handler.
