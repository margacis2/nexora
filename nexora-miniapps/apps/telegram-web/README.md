# Telegram Web Mini-App (NEXORA)

Loads the official `https://web.telegram.org/k/` client inside NEXORA's isolated `"webapp"` Chromium WebView sandbox.

## Architecture & Privacy
- **Official Client Only:** Renders Telegram Web K untouched — phone/QR login, folders, search, reply/forward, reactions, pinned messages, channels, groups, voice notes, stickers, and media previews operate through Telegram's official web app.
- **No Bridge Exposure:** `bridge: false`, `exposeBridge: false`. No private API calls or credential interception.
- **Isolated Storage:** Uses a dedicated Chromium `ProfileStore` partition (`nexora_app_com.nexora.miniapp.telegram`), separate from WhatsApp Web, Instagram, and NEXORA Browser.

## Known Limitations
- Background VoIP calls and closed-app push wakes require native FCM / official Telegram Android client; notifications inside WebView apply while the session is active.
