plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services") // مهم للـ Firebase
}

android {
    namespace = "com.example.my_app"
    compileSdk = 36 // تأكدي من استخدام نسخة SDK حديثة

    defaultConfig {
        applicationId = "com.example.my_app"
        minSdk = flutter.minSdkVersion // أقل نسخة مدعومة من Firebase
        targetSdk = 34
        versionCode = 1
        versionName = "1.0.0"
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
