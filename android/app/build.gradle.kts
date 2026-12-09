plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val isPlayFlavor: Boolean =
    project.findProperty("playFlavor")?.toString()?.toBooleanStrictOrNull() == true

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

    buildTypes {
        release {
            // Release signing falls back to debug keys when keystore properties are not provided.
            // Configure android/key.properties for production distribution signing.
            signingConfig = signingConfigs.getByName("debug")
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
