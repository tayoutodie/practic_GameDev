import io.github.fourlastor.construo.Target

plugins {
    kotlin("jvm")
    application
    id("io.github.fourlastor.construo") version "2.2.1"
}
val gdxVersion: String by project
val texturePacker by configurations.creating
java {
    sourceCompatibility = JavaVersion.VERSION_17
    targetCompatibility = JavaVersion.VERSION_17
}
kotlin { compilerOptions { jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17) } }
dependencies {
    implementation(project(":core"))
    implementation("com.badlogicgames.gdx:gdx-backend-lwjgl3:$gdxVersion")
    runtimeOnly("com.badlogicgames.gdx:gdx-platform:$gdxVersion:natives-desktop")
    runtimeOnly("com.badlogicgames.gdx:gdx-box2d-platform:$gdxVersion:natives-desktop")
    texturePacker("com.badlogicgames.gdx:gdx-tools:$gdxVersion")
}
application { mainClass.set("ru.practice.coinquest.lwjgl3.Lwjgl3LauncherKt") }
sourceSets.main { resources.srcDir(rootProject.file("assets")) }
tasks.named<JavaExec>("run") {
    workingDir = rootProject.file("assets")
    if (System.getProperty("os.name").startsWith("Mac")) jvmArgs("-XstartOnFirstThread")
}
tasks.register<JavaExec>("packTextures") {
    group = "assets"
    description = "Pack original pixel-art files with the official LibGDX TexturePacker."
    classpath = texturePacker
    mainClass.set("com.badlogic.gdx.tools.texturepacker.TexturePacker")
    args(rootProject.file("art").absolutePath, rootProject.file("assets/images").absolutePath, "game")
}
tasks.jar {
    archiveBaseName.set("CoinQuest")
    manifest { attributes("Main-Class" to application.mainClass.get()) }
    duplicatesStrategy = DuplicatesStrategy.EXCLUDE
    dependsOn(configurations.runtimeClasspath)
    from({ configurations.runtimeClasspath.get().map { if (it.isDirectory) it else zipTree(it) } })
    exclude("META-INF/*.SF", "META-INF/*.RSA", "META-INF/*.DSA", "module-info.class")
}
// jpackage creates a self-contained application image and includes a trimmed JVM.
// Run on the target OS: the image contains platform-specific executables.
val packageDesktop by tasks.registering(Exec::class) {
    group = "distribution"
    dependsOn(tasks.jar)
    val jar = tasks.jar.get().archiveFile.get().asFile
    val out = layout.buildDirectory.dir("runtime-image").get().asFile
    inputs.file(jar)
    outputs.dir(out)
    doFirst {
        delete(out)
        out.mkdirs()
        val jpackage = file("${System.getProperty("java.home")}/bin/jpackage" + if (System.getProperty("os.name").startsWith("Windows")) ".exe" else "")
        check(jpackage.exists()) { "Для упаковки установите полноценный JDK 17+ с jpackage." }
        commandLine(jpackage.absolutePath, "--type", "app-image", "--name", "CoinQuest",
            "--input", jar.parentFile.absolutePath, "--main-jar", jar.name,
            "--main-class", application.mainClass.get(), "--dest", out.absolutePath,
            "--java-options", "-Dfile.encoding=UTF-8")
    }
}
tasks.register<Zip>("packageRuntimeZip") {
    group = "distribution"
    dependsOn(packageDesktop)
    from(layout.buildDirectory.dir("runtime-image"))
    archiveBaseName.set("CoinQuest-runtime")
    archiveClassifier.set(System.getProperty("os.name").lowercase().replace(" ", "-"))
    destinationDirectory.set(layout.buildDirectory.dir("distributions"))
}

// Стандартная упаковка курса: платформенный запуск без установленной Java.
construo {
    name.set("CoinQuest")
    humanName.set("CoinQuest: Clockwork Caverns")
    mainClass.set(application.mainClass)
    targets {
        create<Target.Linux>("linuxX64") {
            architecture.set(Target.Architecture.X86_64)
            jdkUrl.set("https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.21.1%2B2/OpenJDK17U-jdk_x64_linux_hotspot_17.0.21.1_2.tar.gz")
            jdkSha256.set("0b0ac5eab6db6abaec68c9913bcddb31321e5da411c45073d520d9c125e6f7b4")
        }
        create<Target.Windows>("winX64") {
            architecture.set(Target.Architecture.X86_64)
            jdkUrl.set("https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.21.1%2B2/OpenJDK17U-jdk_x64_windows_hotspot_17.0.21.1_2.zip")
            jdkSha256.set("eafba0944f777abdc74d5aad16049c9b5a1275b6ce99e2939ba9f7f3e6f08c87")
        }
    }
}
