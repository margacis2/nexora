# WhatsApp Web Mini-App (NEXORA)

Loads the official `https://web.whatsapp.com/` client inside NEXORA's isolated `"webapp"` Chromium WebView sandbox.

## Architecture & Privacy
- **Official Client Only:** Renders `https://web.whatsapp.com/` untouched — QR login, phone-number linking, end-to-end encrypted messaging, voice notes, media/document sharing, groups, and archive/pin/search all operate through WhatsApp's own web client.
- **No Bridge Exposure:** `bridge: false`, `exposeBridge: false`. NEXORA does not intercept messages, credentials, or session tokens.
- **Isolated Storage:** Uses a dedicated Chromium `ProfileStore` partition (`nexora_app_com.nexora.miniapp.whatsapp`), separate from Telegram Web, Instagram, and NEXORA Browser.
- **Why Desktop User-Agent Is Genuinely Required:** Live testing on Android WebView (`TECNO_KI8`, Chromium 160) proved that Meta redirects both Android Mobile and Android Tablet UAs (`Linux; Android ...` without `Mobile`, due to Chromium Client Hints `Sec-CH-UA-Mobile`) via `HTTP 302 -> /mobile/`, which only renders `WAWebMobileLanding.react` (*"Use WhatsApp Web by going to web.whatsapp.com from a browser on your computer"*). Therefore, WhatsApp Web requires `userAgent: "desktop"` (`Chrome/x.x` on Linux `x86_64`) to load `WAWebCometRoot`, while NEXORA removes fixed `zoom: 0.56` down-scaling and defaults `loadWithOverviewMode = false` so chat text stays crisp at 1:1 mobile readability.
- **Same-Phone Official Linking:** Uses WhatsApp's official **Linked Devices** (`QR code` or **`Log in with phone number`** 8-character code) while keeping your primary Android WhatsApp app untouched and logged in.

## Known Limitations
- Because Meta builds `web.whatsapp.com` primarily for wider screens (`min-width: 748px` two-pane workspace), portrait phones pan horizontally or use landscape orientation (`> 748dp`) to view chat list and conversation side-by-side without shrinking text or breaking WhatsApp's internal DOM. Users can optionally toggle `Fit Width` or `Desktop Site` in the NEXORA shell menu.
- Background push notifications depend on the active WebView session while NEXORA is running; persistent closed-app push requires Google Play Services + official WhatsApp Android app.
