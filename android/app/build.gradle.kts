import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// A chave da loja fica só no computador de quem publica: android/key.properties,
// que o git ignora. Ver docs/PUBLICAR_NA_LOJA.md.
val storeKey = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

android {
    namespace = "com.mpdevelop.pump_arena"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Exigido pelos lembretes agendados.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // Não muda nunca mais depois da primeira publicação.
        applicationId = "com.mpdevelop.pump_arena"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (!storeKey.isEmpty) {
            create("store") {
                storeFile = rootProject.file(storeKey.getProperty("storeFile"))
                storePassword = storeKey.getProperty("storePassword")
                keyAlias = storeKey.getProperty("keyAlias")
                keyPassword = storeKey.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Sem a chave da loja, sai assinado como teste, e a loja recusa.
            signingConfig = signingConfigs.findByName("store")
                ?: signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
