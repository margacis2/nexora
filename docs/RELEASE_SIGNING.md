# NEXORA Android Release Signing Guide

`android/app/build.gradle.kts` requires a real release keystore configured via
`android/key.properties` for production distribution. Silent fallback to Android
debug signing keys has been removed so debug-signed artifacts are never shipped
by mistake.

## 1. Generate a Release Keystore

Using `keytool` (included with Java 17 / Android Studio JBR):

```bash
keytool -genkeypair -v \
  -keystore android/app/nexora-release.jks \
  -alias nexora \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000
```

Keep `android/app/nexora-release.jks` backed up securely outside the Git
repository. `.gitignore` blocks `*.jks`, `*.keystore`, `*.p12`, and
`android/key.properties`.

## 2. Create `android/key.properties`

Copy `android/key.properties.example` to `android/key.properties`:

```properties
storePassword=<your-keystore-password>
keyPassword=<your-key-password>
keyAlias=nexora
storeFile=nexora-release.jks
```

> Note: `storeFile` in `android/key.properties` is resolved relative to
> `android/app/` (for example `nexora-release.jks` looks for
> `android/app/nexora-release.jks`), or you may supply an absolute path.

## 3. Build Signed Split APKs & App Bundle

```bash
flutter build apk --release --split-per-abi
flutter build appbundle --release
```

### Play-Compliant Flavor (without `MANAGE_EXTERNAL_STORAGE`)

```bash
flutter build apk --release --split-per-abi -PplayFlavor=true
flutter build appbundle --release -PplayFlavor=true
```

## 4. Local Unprovisioned Test Builds (Non-Distribution Only)

If you are only verifying Release compilation/R8 shrinking locally without a
release keystore yet, you must explicitly opt in rather than relying on a silent
fallback:

```bash
flutter build apk --release --split-per-abi -PnexoraAllowDebugSign=true
```
