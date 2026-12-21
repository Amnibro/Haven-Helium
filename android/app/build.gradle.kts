plugins { id("com.android.application") }
val sdlJava = System.getenv("SDL_JAVA") ?: "${System.getProperty("user.home")}/.goose/pkg/github.com/aardappel/goose_gfx/v1/third_party/SDL/android-project/app/src/main/java"
android {
    namespace = "com.havenapp.helium"
    compileSdk = 36
    defaultConfig {
        applicationId = "com.havenapp.helium"
        minSdk = 26
        targetSdk = 36
        versionCode = (providers.gradleProperty("hv.code").orNull ?: "90500").toInt()
        versionName = providers.gradleProperty("hv.ver").orNull ?: "9.5.0"
        ndk { abiFilters += (providers.gradleProperty("abis").orNull ?: "arm64-v8a").split(",") }
    }
    sourceSets { getByName("main") { java.srcDir(sdlJava) } }
    buildTypes { release { signingConfig = signingConfigs.getByName("debug"); isMinifyEnabled = false } }
    packaging { jniLibs { useLegacyPackaging = false } }
    compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }
}
val bridgeDir = layout.buildDirectory.dir("helium")
val compileBridge by tasks.registering(Exec::class) {
    workingDir("../bridge")
    inputs.file("../bridge/android.he")
    outputs.file(bridgeDir.map { it.file("android-host") })
    commandLine(System.getenv("HCN") ?: "hcn", "build", "android.he", "-o", bridgeDir.get().file("android-host").asFile)
}
val emitBridge by tasks.registering(Exec::class) {
    dependsOn(compileBridge)
    inputs.files(compileBridge)
    outputs.dir(bridgeDir.map { it.dir("classes") })
    commandLine(bridgeDir.get().file("android-host").asFile, bridgeDir.get().dir("classes").asFile)
}
val bridgeJar by tasks.registering(Jar::class) {
    archiveFileName.set("haven-android.jar")
    from(emitBridge)
}
dependencies { implementation(files(bridgeJar)) }
