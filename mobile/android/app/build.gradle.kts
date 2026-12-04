import java.io.FileInputStream
import java.util.Properties
import org.gradle.api.GradleException

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val isReleaseBuildRequested = gradle.startParameter.taskNames.any {
    it.contains("Release", ignoreCase = true)
}

if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
} else if (isReleaseBuildRequested) {
    throw GradleException(
        "Missing android/key.properties for release signing. " +
            "Copy mobile/android/key.properties.example to mobile/android/key.properties " +
            "and configure your Play Store upload keystore."
    )
}

android {
    namespace = "com.raflimaulana.moneytrack"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.raflimaulana.moneytrack"
        minSdk = maxOf(flutter.minSdkVersion, 23)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            create("release") {
                val alias = keystoreProperties.getProperty("keyAlias")?.trim()
                val kPass = keystoreProperties.getProperty("keyPassword")?.trim()
                val sFile = keystoreProperties.getProperty("storeFile")?.trim()
                val sPass = keystoreProperties.getProperty("storePassword")?.trim()
                if (alias.isNullOrEmpty() || kPass.isNullOrEmpty() || sFile.isNullOrEmpty() || sPass.isNullOrEmpty()) {
                    throw GradleException("Incomplete android/key.properties: keyAlias, keyPassword, storeFile, and storePassword are all required.")
                }
                keyAlias = alias
                keyPassword = kPass
                storeFile = file(sFile)
                storePassword = sPass
            }
        }
    }

    buildTypes {
        release {
            if (keystorePropertiesFile.exists()) {
                signingConfig = signingConfigs.getByName("release")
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

flutter {
    source = "../.."
}
