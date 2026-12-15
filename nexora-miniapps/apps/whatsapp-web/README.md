# WhatsApp Web Mini-App (NEXORA)

Loads the official `https://web.whatsapp.com/` client inside NEXORA's isolated `"webapp"` Chromium WebView sandbox.

## Architecture & Privacy
- **Official Client Only:** Renders `https://web.whatsapp.com/` untouched — QR login, phone-number linking, end-to-end encrypted messaging, voice notes, media/document sharing, groups, and archive/pin/search all operate through WhatsApp's own web client.
- **No Bridge Exposure:** `bridge: false`, `exposeBridge: false`. NEXORA does not intercept messages, credentials, or session tokens.
- **Isolated Storage:** Uses a dedicated Chromium `ProfileStore` partition (`nexora_app_com.nexora.miniapp.whatsapp`), separate from Telegram Web, Instagram, and NEXORA Browser.
- **Desktop User-Agent:** WhatsApp Web restricts mobile browsers to a landing page, so this package defaults to `userAgent: "desktop"` (version-matched Chromium desktop UA, switchable anytime in the NEXORA shell menu).

## Known Limitations
- Because WhatsApp Web is designed by Meta primarily for desktop viewports, pinch/overview zoom may be used on narrow phones, and certain native-only features (such as native cellular callKit background wakeups or OS-level contact sync without permission) are governed by WhatsApp Web in Android WebView.
- Background push notifications depend on the active WebView session while NEXORA is running; persistent closed-app push requires Google Play Services + official WhatsApp Android app.
