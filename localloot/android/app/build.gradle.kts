// The Gradle plugins this app needs. Comments inside this block must sit on their own line: Gradle cannot read a comment at the end of a line here.
plugins {
    // Builds an Android app
    id("com.android.application")
    // START: FlutterFire Configuration
    // Reads the Firebase settings file
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    // Builds the Flutter part
    id("dev.flutter.flutter-gradle-plugin")
}

android { // Settings for the Android app
    namespace = "com.example.localloot" // Package name of the Android code
    compileSdk = flutter.compileSdkVersion // Android version used to compile
    ndkVersion = flutter.ndkVersion // Version of the native tools

    compileOptions { // Java settings
        sourceCompatibility = JavaVersion.VERSION_17 // The code is written for Java 17
        targetCompatibility = JavaVersion.VERSION_17 // The result runs on Java 17
    }

    defaultConfig { // Settings shared by all builds
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.localloot" // The unique id of the app on a phone
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion // Oldest Android version that is supported
        targetSdk = flutter.targetSdkVersion // Android version the app is made for
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode // Internal version number
        versionName = flutter.versionName // Version shown to users
    }

    buildTypes { // The kinds of builds
        release { // The build that is given to users
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug") // Signed with the test key for now
        }
    }
}

kotlin { // Kotlin settings
    compilerOptions { // Options for the Kotlin compiler
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17 // Makes code for Java 17
    }
}

flutter { // Flutter settings
    source = "../.." // Where the Flutter project is
}
