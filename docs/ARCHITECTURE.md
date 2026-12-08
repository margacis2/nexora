# NEXORA Architecture

## Overview

NEXORA is a **feature-first modular monolith** in Flutter (`com.nexora.app`, `minSdk = 26`, `compileSdk = 37`) designed around a thin, security-hardened host shell and an extensible, origin-isolated `.nexora` mini-app ecosystem.

```text
+-------------------------------------------------------------------+
|                        NEXORA Flutter UI                          |
|  Home Dashboard  |  Explore  |  Universal Search  |  Settings     |
|  Built-in Tools (Converter, PDF, Image, Browser, Calendar, etc.)  |
|  Mini-App Store  |  Media Center  |  Documents  |  AI / Maps      |
+-------------------------------+-----------------------------------+
                                |
      +-------------------------+-------------------------+
      v                         v                         v
+------------+       +--------------------+      +-----------------+
| Drift +    |       | Mini-App Runtime   |      | Platform Channels|
| System     |       | - Local Origin HTTP|      | - Keystore AES  |
| SQLite     |       | - CSP & Token Gate |      | - PdfRenderer / |
| (21 Tables)|       | - Permission Mgr   |      |   PdfDocument   |
+------------+       +--------------------+      | - Intents & PiP |
                                                 +-----------------+
```

## Directory Structure

- `lib/app/` — App bootstrap, Riverpod providers, Material 3 Light/Dark theme tokens, GoRouter navigation.
- `lib/core/` — Database (`AppDatabase` + Drift migrations), Security (`SecurityService`), Mini-App Installer (`MiniAppInstallerService`, `MiniAppManifest`), Runtime (`MiniAppLocalOriginServer`, `MiniAppBridgeHandler`), Registry (`MiniAppRegistryService`), Permissions, Notifications, Search, Redacting Logger.
- `lib/features/` — Self-contained UI modules (`home`, `explore`, `search`, `miniapp_store`, `miniapp_runtime`, `productivity`, `documents`, `media_center`, `finance`, `file_manager`, `communication`, `ai_center`, `maps`, `settings`).
- `lib/platform/android/` — Typed Dart wrappers over Kotlin `MainActivity.kt` & `PdfToolboxPlugin.kt`.
- `miniapp-sdk/` — Official JS SDK, TypeScript `.d.ts` definitions, docs, and 3 offline example mini-apps.
- `nexora-miniapps/` — Complete GitHub registry repository template (`registry/`, `categories/`, `apps/`, `developer/`, `.github/workflows/`).
