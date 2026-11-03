import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Final store identifier: a human decision, permanent after the first upload
// (docs/DECISIONS.md D-17, docs/HUMAN_ACTIONS.md). Change it here only.
val appIdBase = "com.example.grocery_app"

// Release signing comes from android/key.properties (gitignored), e.g.
//   storeFile=/absolute/path/upload-keystore.jks
//   storePassword=...
//   keyAlias=upload
//   keyPassword=...
// CI can create the file from encrypted secrets.
val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}
val hasReleaseKeystore = keystoreProperties.getProperty("storeFile") != null

android {
    namespace = "com.example.grocery_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildFeatures {
        resValues = true
    }

    defaultConfig {
        applicationId = appIdBase
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Must match FLAVOR in config/<flavor>.json (checked at startup).
    flavorDimensions += "environment"
    productFlavors {
        create("dev") {
            dimension = "environment"
            applicationIdSuffix = ".dev"
            versionNameSuffix = "-dev"
            resValue("string", "app_name", "Grocery Dev")
        }
        create("staging") {
            dimension = "environment"
            applicationIdSuffix = ".staging"
            versionNameSuffix = "-staging"
            resValue("string", "app_name", "Grocery Staging")
        }
        create("prod") {
            dimension = "environment"
            resValue("string", "app_name", "Grocery App")
        }
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Without key.properties, non-prod release builds fall back to the
            // debug key so `flutter run --release` and CI smoke builds work.
            // Prod release tasks fail instead (see below).
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

// Never produce a debug-signed production artifact. Checked when the task
// graph is ready, i.e. before any task runs, for every prod-release task
// (bundle, assemble, package, sign, install).
gradle.taskGraph.whenReady {
    val buildsProdRelease = allTasks.any { it.name.contains("ProdRelease") }
    if (buildsProdRelease && !hasReleaseKeystore) {
        throw GradleException(
            "Prod release builds require android/key.properties with an upload " +
                "keystore. See docs/HUMAN_ACTIONS.md (Android signing).",
        )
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
