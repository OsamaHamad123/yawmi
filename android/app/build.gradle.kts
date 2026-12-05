import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing comes from android/key.properties (gitignored, never
// committed; see docs/release.md). Without it, release builds fall back to the
// debug key so `flutter build apk --release` keeps working on any machine,
// but such an APK can't update an install signed with the real key.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

fun keystoreProperty(name: String): String =
    keystoreProperties.getProperty(name)?.trim()?.takeIf { it.isNotEmpty() }
        ?: throw GradleException("android/key.properties is missing '$name' (see docs/release.md)")

// Only warn when a release task was actually requested, so debug builds stay quiet.
val isReleaseBuildRequested =
    gradle.startParameter.taskNames.any { it.contains("Release", ignoreCase = true) }
if (!hasReleaseKeystore && isReleaseBuildRequested) {
    logger.warn(
        "WARNING: android/key.properties not found. The release build is signed with " +
            "the DEBUG key. Fine for local testing, NOT for distribution. See docs/release.md.",
    )
}

android {
    namespace = "com.osamahamad.yawmi"
    // flutter_local_notifications 23 is compiled against API 37 and requires
    // the app to use at least the same compileSdk (Flutter's default is 36).
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Needed by flutter_local_notifications (java.time on old Androids).
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Stays "yawmi" (not "daab") on purpose: changing it would make the
        // rebranded app a different app that can't update existing installs.
        applicationId = "com.osamahamad.yawmi"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Both come from `version: x.y.z+N` in pubspec.yaml (name = x.y.z,
        // code = N), or from --build-name / --build-number on the command line.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                // storeFile is resolved relative to android/app/ (Flutter's
                // convention); an absolute path works too.
                storeFile = file(keystoreProperty("storeFile"))
                storePassword = keystoreProperty("storePassword")
                keyAlias = keystoreProperty("keyAlias")
                keyPassword = keystoreProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig =
                if (hasReleaseKeystore) {
                    signingConfigs.getByName("release")
                } else {
                    signingConfigs.getByName("debug")
                }
            // R8 code shrinking/obfuscation + removal of unused resources.
            // Plugins that use reflection (Gson in flutter_local_notifications,
            // WorkManager workers) are covered by proguard-rules.pro.
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
