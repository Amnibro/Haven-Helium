import groovy.json.JsonSlurper
import java.util.Properties
plugins { id("com.android.application") }
val sdlJava = System.getenv("SDL_JAVA") ?: "${System.getProperty("user.home")}/.goose/pkg/github.com/aardappel/goose_gfx/v1/third_party/SDL/android-project/app/src/main/java"
val appId = "com.havenapp.mobile"
val google = System.getenv("HV_GOOGLE")?.let { file(it) }?.takeIf { it.isFile }?.let { JsonSlurper().parse(it) as Map<*, *> }
val googleClient = (google?.get("client") as? List<*>)?.map { it as Map<*, *> }?.firstOrNull { ((it["client_info"] as Map<*, *>)["android_client_info"] as Map<*, *>)["package_name"] == appId }
val keys = System.getenv("HV_KEYS")?.let { file(it) }?.takeIf { it.isFile }?.let { f -> Properties().apply { f.inputStream().use { load(it) } } }
android {
    namespace = "com.havenapp.helium"
    compileSdk = 36
    defaultConfig {
        applicationId = appId
        minSdk = 26
        targetSdk = 36
        versionCode = (providers.gradleProperty("hv.code").orNull ?: "90600").toInt()
        versionName = providers.gradleProperty("hv.ver").orNull ?: "9.6.0"
        ndk { abiFilters += (providers.gradleProperty("abis").orNull ?: "arm64-v8a").split(",") }
        googleClient?.let { c ->
            val project = google!!["project_info"] as Map<*, *>
            resValue("string", "google_app_id", (c["client_info"] as Map<*, *>)["mobilesdk_app_id"].toString())
            resValue("string", "gcm_defaultSenderId", project["project_number"].toString())
            resValue("string", "project_id", project["project_id"].toString())
            resValue("string", "google_api_key", ((c["api_key"] as List<*>).first() as Map<*, *>)["current_key"].toString())
        }
    }
    buildFeatures { resValues = true }
    sourceSets { getByName("main") { java.srcDir(sdlJava) } }
    keys?.let { k -> signingConfigs { create("haven") { storeFile = file(System.getenv("HV_KEYS")).resolveSibling(file(k.getProperty("storeFile")).name); storePassword = k.getProperty("storePassword"); keyAlias = k.getProperty("keyAlias"); keyPassword = k.getProperty("keyPassword") } } }
    buildTypes {
        debug { resValue("string", "admob_app_id", "ca-app-pub-3940256099942544~3347511713") }
        release { resValue("string", "admob_app_id", "ca-app-pub-8345487545441889~5414583241"); signingConfig = signingConfigs.getByName(if (keys != null) "haven" else "debug"); isMinifyEnabled = true; proguardFiles("keep.pro") }
    }
    packaging { jniLibs { useLegacyPackaging = true } }
    compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }
}
val checkPush by tasks.registering {
    val ready = googleClient != null || System.getenv("HV_NO_PUSH") == "1"
    doLast { if (!ready) throw GradleException("Push cannot work in this build. Point HV_GOOGLE at the google-services.json that lists $appId, or set HV_NO_PUSH=1 to build without push.") }
}
tasks.matching { it.name == "preReleaseBuild" }.configureEach { dependsOn(checkPush) }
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
dependencies {
    implementation(files(bridgeJar))
    implementation("com.google.protobuf:protobuf-javalite:4.33.5")
    implementation("androidx.activity:activity:1.13.1")
    implementation("androidx.fragment:fragment:1.9.2")
    implementation("com.google.firebase:firebase-messaging:26.0.3")
    implementation("com.google.android.play:app-update:2.1.0")
    implementation("com.google.android.gms:play-services-ads:25.6.0")
}
