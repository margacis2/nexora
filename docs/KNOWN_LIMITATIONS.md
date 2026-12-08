# NEXORA Known Limitations

1. **Physical Device / Emulator Verification:**
   - The development environment had no physical Android device (`adb devices` empty) and no Android emulator AVDs/system images installed.
   - All Dart logic, Drift database operations & migrations, security primitives, `.nexora` package verification/runtime origin isolation, and responsive UI layouts were verified via `flutter analyze` (0 issues) and `flutter test` (`39/39` passing). Milestone 1 Core debug and release split APKs compiled and measured on disk (`build/app/outputs/flutter-apk/`), while the post-Milestone 1 full APK/AAB rebuild and live device QA remain pending network Maven resolution (`dl.google.com` / `repo1.maven.org` `RCODE_REFUSED` offline block) and a physical device.

2. **Android WebView Process Isolation:**
   - Android WebView executes inside the host app's process UID. Origin isolation, disabled `file://` access, strict CSP, and session-pinned bridge tokens enforce logical isolation, rather than OS-level per-mini-app multi-process sandboxing.

3. **External Website Embedding Restrictions:**
   - Services such as WhatsApp Web and Instagram enforce `X-Frame-Options`, WebAuth/UA checks, or anti-embedding protections that block mobile WebViews. NEXORA detects/labels these explicitly as Type C external integrations and routes them to the official app or external browser.

4. **PDF Text Search on Android API < 35:**
   - Native structured text extraction (`PdfRenderer.Page.getTextContents()`) is only available on Android 15 (API 35+). On API 26–34, PDF search falls back to uncompressed literal PDF text scanning and cannot index compressed/scanned streams without adding PDFium (~12–15 MB).

5. **Office Documents (DOCX/XLSX/PPTX):**
   - Built-in support is explicitly **read-only text/table/slide preview**. Full editing or legacy binary `.doc`/`.xls`/`.ppt` rendering requires opening in Collabora Office, ONLYOFFICE, or an external installed viewer.

6. **Media Transport & Codecs:**
   - Media3 (`just_audio` + `video_player`) supports codecs provided by the device's Android OS and ExoPlayer. Exotic containers/codecs requiring `libVLC` are intentionally excluded to maintain `< 25 MB` core APK size. Background lock-screen media notification transport (`MediaSession` service) is deferred to an optional media service milestone; `AudioSession` manages audio focus cleanly while active.

7. **Release Signing Configuration:**
   - `android/app/build.gradle.kts` falls back to Android debug signing keys when no `android/key.properties` release keystore is supplied, allowing reproducible local release APK builds while requiring a production keystore before Play Store distribution.

8. **GitHub Live Repository Reachability:**
   - `github.com/margacis2/nexora-miniapps` was checked prior to initialization and did not exist publicly (and direct GitHub HTTPS requests timed out in the build sandbox). The full repository structure, validation workflows, and bundled offline registry seed (`assets/registry/apps.json`) are included locally and ready to push.
