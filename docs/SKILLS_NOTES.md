# NEXORA v0.1.1 Skills & Constraints Notes

1. **Drift migrations:** Bump `schemaVersion`, add additive `if (from < N)` blocks (`createTable`/`addColumn`/`createIndex`), never drop/rename existing tables or columns, and test upgrades from previous schema version (`drift: ^2.35.4`).
2. **JSON Schema & Manifest v2:** Keep old v1 manifests valid with safe defaults; enforce HTTPS-only `startUrl`, host inside `allowedHosts`, reject IP/localhost/shorteners, reject unknown permissions, and reserve/reject `payments`.
3. **Riverpod state:** Use `Notifier`/`Provider` patterns matching `flutter_riverpod: ^3.5.0`; avoid deprecated legacy providers.
4. **WebView & Profile API:** Repo uses `androidx.webkit:webkit:1.15.0` (`minSdk = 26`); guard `WebViewFeature.MULTI_PROFILE` before `ProfileStore`/`setProfile`, keep `allowFileAccess=false`, `allowContentAccess=false`, `MIXED_CONTENT_NEVER_ALLOW`, Safe Browsing on, hardware layer on.
5. **Process isolation (`:web`):** Separate `WebShellActivity` with `android:process=":web"`, `documentLaunchMode="intoExisting"`, distinct data URI per app; call `WebView.setDataDirectorySuffix` in `:web` before creating the first WebView.
6. **Platform channels & memory:** Pass only validated manifest JSON & permission grants over `com.nexora.app/webshell`; cap warm shells (max 2), handle `onTrimMemory`, save URL/scroll state on stop/trim, and never keep hidden WebViews in the main process.
7. **Security boundary:** `allowedHosts` is UX scoping only — real protection is NO `NexoraBridge` on external pages, file/content access off, Safe Browsing on, HTTPS only.
8. **Permissions:** Fixed vocabulary (`internet`, `camera`, `microphone`, `location`, `files.pick`, `files.save`, `clipboard`, `notifications`, `share`); reject `payments`; degrade gracefully on Deny; link system settings on permanent denial.
9. **Community pipeline & Actions:** Issue forms carry JSON only; treat issue bodies as untrusted — NEVER interpolate issue body into `run:` shell expressions; parse via `actions/github-script` or env var; never auto-merge.
10. **ThemeExtension & WCAG:** Add `NexoraTokens` `ThemeExtension<NexoraTokens>` with `copyWith`/`lerp`; enforce ≥ 4.5:1 contrast ratio for text on custom backgrounds.
11. **Performance:** No extra font files, no continuous DOM polling, no unredacted URL/cookie/content logs; keep `NexoraLogger` redaction intact.
