import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val isPlayFlavor: Boolean =
    project.findProperty("playFlavor")?.toString()?.toBooleanStrictOrNull() == true
val allowDebugSign: Boolean =
    project.findProperty("nexoraAllowDebugSign")?.toString()?.toBooleanStrictOrNull() == true

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val hasKeystoreConfig = keystorePropertiesFile.exists()
if (hasKeystoreConfig) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

android {
    namespace = "com.nexora.app"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        buildConfig = true
    }

    sourceSets {
        getByName("main") {
            if (!isPlayFlavor) {
                // Merges MANAGE_EXTERNAL_STORAGE only for sideload builds (default);
                // pass -PplayFlavor=true to produce a Play-compliant SAF + MediaStore build.
                getByName("release").manifest.srcFile("src/sideload/AndroidManifest.xml")
                getByName("debug").manifest.srcFile("src/sideload/AndroidManifest.xml")
            }
        }
    }

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.nexora.app"
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true
        buildConfigField("boolean", "IS_PLAY_FLAVOR", isPlayFlavor.toString())
    }

    signingConfigs {
        if (hasKeystoreConfig) {
            create("release") {
                val aliasProp = keystoreProperties.getProperty("keyAlias")
                    ?: throw GradleException("Missing keyAlias in android/key.properties")
                val keyPassProp = keystoreProperties.getProperty("keyPassword")
                    ?: throw GradleException("Missing keyPassword in android/key.properties")
                val storePassProp = keystoreProperties.getProperty("storePassword")
                    ?: throw GradleException("Missing storePassword in android/key.properties")
                val storeFileProp = keystoreProperties.getProperty("storeFile")
                    ?: throw GradleException("Missing storeFile in android/key.properties")
                keyAlias = aliasProp
                keyPassword = keyPassProp
                storePassword = storePassProp
                storeFile = file(storeFileProp)
            }
        }
    }

    buildTypes {
        release {
            // Release signing requires android/key.properties (no silent debug-key fallback).
            // See docs/RELEASE_SIGNING.md to generate a keystore & android/key.properties.
            signingConfig = when {
                hasKeystoreConfig -> signingConfigs.getByName("release")
                allowDebugSign -> signingConfigs.getByName("debug")
                else -> {
                    val requestedRelease = gradle.startParameter.taskNames.any {
                        it.contains("Release", ignoreCase = true)
                    }
                    if (requestedRelease) {
                        throw GradleException(
                            "Release signing requires android/key.properties. " +
                                "Copy android/key.properties.example to android/key.properties " +
                                "(see docs/RELEASE_SIGNING.md), or pass -PnexoraAllowDebugSign=true " +
                                "explicitly for non-distribution local test builds."
                        )
                    }
                    null
                }
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("androidx.webkit:webkit:1.15.0")
}

flutter {
    source = "../.."
}
