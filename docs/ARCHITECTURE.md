# NEXORA Architecture

## Overview

NEXORA is structured as a **feature-first modular monolith** written in Flutter/Dart targeting Android (`com.nexora.app`, `minSdk = 26`). Its primary architectural constraint is keeping the host application lightweight while running extensible mini-apps and optional integrations safely.

## Architectural Layers

1. **`lib/app/` — Application Shell & Wiring**
   - `bootstrap/` & `providers/`: Riverpod 3 dependency injection and startup initialization (`appBootstrapProvider`, `themeModeProvider`).
   - `router/`: Declarative `GoRouter` navigation with `StatefulShellRoute.indexedStack` across the 4 primary destinations (`Home`, `Explore`, `Search`, `Settings`) and deep-linkable feature routes.
   - `theme/`: Material 3 semantic tokens (`NexoraTokens`, `NexoraTheme`) supporting dark/light themes, contrast >= 4.5:1, and reduced-motion transitions.

2. **`lib/core/` — Platform Core Services**
   - `database/`: Drift + SQLite via `drift_sqflite` (`sqflite` -> Android system SQLite, zero bundled native `.so` SQLite overhead) with indexed tables and versioned `MigrationStrategy`.
   - `security/`: Android Keystore AES-256-GCM master key wrapper (`MainActivity.kt` channel `com.nexora.app/security`), `FlutterSecureStorage`, PBKDF2-HMAC-SHA256 + AES-256-GCM encrypted backup/restore, SHA-256 verification, and Ed25519 signature verification.
   - `notifications/`: Shared on-device Notification Center paired with Android `NotificationManager` (`flutter_local_notifications`), per-module toggles, and lock-screen private visibility by default.
   - `search/`: Local-first `UniversalSearchService` indexing modules, mini-apps, notes, events, expenses, bookmarks, map places, and recent activities without external telemetry.
   - `logging/`: `NexoraLogger` with automatic token/API-key redaction.

3. **`lib/platform/android/` — Native Platform Channel**
   - Bridges Flutter to Android Keystore, vetted package visibility checks (`<queries>`), and scheme-allowlisted external intents (`https`, `http`, `tel`, `sms`, `smsto`, `mailto`, `geo`).

4. **`lib/features/` & `lib/shared/` — Feature Modules & Shared UI**
   - `AdaptiveShell` switches dynamically between `NavigationBar` (`<= 600dp`) and `NavigationRail` (`> 600dp`), adapting to phones from `320px` width up to tablets and landscape windows.
