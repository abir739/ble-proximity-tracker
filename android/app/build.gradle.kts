plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.abir.ble_tracker"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Required by flutter_local_notifications (uses Java 8+ APIs).
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.abir.ble_tracker"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion // BLE requires API 21 minimum
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}

// When BLE_TRACKER_BUILD_DIR redirects the real build output elsewhere (see
// android/build.gradle.kts — works around a persistent Windows file-lock
// under the default build/ path), Flutter's own tooling still only looks
// for the finished APK at the DEFAULT path. This mirrors just the small
// "outputs" folder there after every build so `flutter run`/`flutter build`
// succeed without any manual step, on any machine (a no-op copy onto itself
// when the override isn't set, i.e. every machine other than this one).
tasks.matching { it.name == "assembleDebug" || it.name == "assembleRelease" }.configureEach {
    doLast {
        val overrideOutputs = layout.buildDirectory.dir("outputs").get().asFile
        val defaultOutputs = File(rootProject.projectDir, "../build/app/outputs")
        if (overrideOutputs.canonicalPath != defaultOutputs.canonicalPath) {
            defaultOutputs.mkdirs()
            overrideOutputs.copyRecursively(defaultOutputs, overwrite = true)
        }
    }
}
