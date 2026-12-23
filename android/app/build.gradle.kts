plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.amhafidh.my_expenses"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = "com.amhafidh.my_expenses"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Key moja kila mara, ili APK mpya iingie juu ya ya zamani
    val key = rootProject.file("../private/app-key.jks")
    signingConfigs {
        create("release") {
            storeFile = key
            storePassword = "my-expenses"
            keyAlias = "app"
            keyPassword = "my-expenses"
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (key.exists()) "release" else "debug")
        }
    }
}

flutter {
    source = "../.."
}
