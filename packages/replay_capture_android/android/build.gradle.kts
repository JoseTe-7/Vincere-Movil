group = "io.github.instantreplay.replay_capture_android"
version = "1.0-SNAPSHOT"

buildscript {
    val kotlinVersion = "2.3.20"
    repositories {
        google()
        mavenCentral()
    }

    dependencies {
        classpath("com.android.tools.build:gradle:9.0.1")
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:$kotlinVersion")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

plugins {
    id("com.android.library")
}

android {
    namespace = "io.github.instantreplay.replay_capture_android"

    compileSdk = 36

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    sourceSets {
        getByName("main") {
            java.srcDirs("src/main/kotlin")
        }
        getByName("test") {
            java.srcDirs("src/test/kotlin")
        }
    }

    defaultConfig {
        minSdk = 27
        // Propagate yt-dlp reflection keep rules to apps consuming this local Flutter plugin.
        consumerProguardFiles("consumer-rules.pro")
    }

    testOptions {
        unitTests {
            isIncludeAndroidResources = true
            all {
                it.useJUnitPlatform()

                it.outputs.upToDateWhen { false }

                it.testLogging {
                    events("passed", "skipped", "failed", "standardOut", "standardError")
                    showStandardStreams = true
                }
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // Must match the version bundled by flutter_webrtc so the APK has a single copy of org.webrtc.
    implementation("io.github.webrtc-sdk:android:150.7871.04")

    // External YouTube live input: yt-dlp resolves the current HLS URL; Media3 decodes it to
    // CaptureEngine's SurfaceTexture so the existing H.264 ring-buffer and clip assembler are reused.
    // youtubedl-android includes ARMv7 binaries needed by the Galaxy Tab SM-T580.
    implementation("io.github.junkfood02.youtubedl-android:library:0.18.1")
    implementation("androidx.media3:media3-exoplayer:1.11.1")
    implementation("androidx.media3:media3-exoplayer-hls:1.11.1")

    testImplementation("org.jetbrains.kotlin:kotlin-test")
}
