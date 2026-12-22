@file:Suppress("DEPRECATION")

// ─────────────────────────────────────────────────
//  FreshGuard AI – app/build.gradle.kts
// ─────────────────────────────────────────────────

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    // Flutter Gradle Plugin must be applied last
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace  = "com.freshguard.freshguard_ai"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    // ── Default Config ────────────────────────────────
    defaultConfig {
        applicationId  = "com.freshguard.freshguard_ai"
        // camera_android_camerax (live video inspection) requires API 23+.
        minSdk         = maxOf(23, flutter.minSdkVersion)
        targetSdk      = flutter.targetSdkVersion
        versionCode    = flutter.versionCode
        versionName    = flutter.versionName
        resourceConfigurations += listOf("ar", "en")
    }

    // ── Signing ───────────────────────────────────────
    signingConfigs {
        getByName("debug") {
            storeFile = file("${System.getProperty("user.home")}/.android/debug.keystore")
            storePassword = "android"
            keyAlias      = "androiddebugkey"
            keyPassword   = "android"
        }
    }

    // ── Build Types ───────────────────────────────────
    buildTypes {
        getByName("debug") {
            isDebuggable = true
            signingConfig = signingConfigs.getByName("debug")
        }
        getByName("release") {
            isMinifyEnabled   = false
            isShrinkResources = false
            // Signed with debug key until a production keystore is added
            signingConfig = signingConfigs.getByName("debug")
        }
    }

    // ── Lint ──────────────────────────────────────────
    lint {
        disable += "InvalidPackage"
        checkReleaseBuilds = false
        abortOnError       = false
    }

    // ── Packaging ─────────────────────────────────────
    packaging {
        resources {
            excludes += listOf(
                "META-INF/LICENSE",
                "META-INF/LICENSE.txt",
                "META-INF/NOTICE",
                "META-INF/NOTICE.txt",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
