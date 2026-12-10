# Instagram Web Mini-App for NEXORA

Loads the **official `https://www.instagram.com/` mobile web experience** inside NEXORA's isolated `webapp` WebView runtime.

## Legal & Safety Notice

- **Official Web Experience Only:** This package simply opens `https://www.instagram.com/` in an isolated WebView with its own cookie jar and DOM storage.
- **No Private API / No Scraping / No Credential Capture:** It does not call private Instagram APIs, scrape user data, intercept credentials, bypass login, or remove ads beyond hiding "Open in app" install banners.
- **User Login:** Users sign in directly on Instagram's own official login page.
- **Unofficial Wrapper:** This is an independent, unofficial wrapper and is **not affiliated with, endorsed by, or sponsored by Meta Platforms, Inc.**
- **Native-Only Limitations:** Features exclusive to the native Android Instagram app (such as certain AR camera effects, live filters, and native-only DM features) are not available in mobile web.

## Updating Cosmetic Selectors

If Instagram changes its web markup and an "Open in app" banner reappears:
1. Open `inject/instagram.css`.
2. Edit the rules under the `SELECTORS THAT MAY BREAK` section.
3. Bump `cssVersion` in `manifest.json` and rebuild with:
   ```sh
   dart run scripts/build_miniapps.dart instagram
   ```
