import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The release key, from android/key.properties (kept out of the repository,
// as is the keystore it names):
//
//     storePassword=...
//     keyPassword=...
//     keyAlias=...
//     storeFile=C:/path/to/release.jks
//
// Without it, a release build is signed with the debug key, so that the
// project still builds for anyone; such a build cannot update one signed
// with the release key.
val keyProperties =
    rootProject.file("key.properties").takeIf { it.isFile }?.let { file ->
        Properties().apply { file.inputStream().use { load(it) } }
    }
if (keyProperties == null) {
    logger.warn(
        "WARNING: android/key.properties not found: the release build is " +
            "signed with the DEBUG key. It cannot update an install signed " +
            "with the release key.",
    )
}

android {
    namespace = "com.zulfiqarhashim.mizanalarood"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.zulfiqarhashim.mizanalarood"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // The name under the icon; the development builds have their own.
        manifestPlaceholders["appLabel"] = "ميزان العروض"
    }

    signingConfigs {
        if (keyProperties != null) {
            create("release") {
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        // Debug and profile builds are another app on the device, so that
        // running or testing one never replaces the release build, nor its
        // data.
        debug {
            applicationIdSuffix = ".dev"
            manifestPlaceholders["appLabel"] = "ميزان (تطوير)"
        }
        maybeCreate("profile").apply {
            applicationIdSuffix = ".dev"
            manifestPlaceholders["appLabel"] = "ميزان (تطوير)"
        }
        release {
            signingConfig =
                if (keyProperties != null) {
                    signingConfigs.getByName("release")
                } else {
                    signingConfigs.getByName("debug")
                }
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
