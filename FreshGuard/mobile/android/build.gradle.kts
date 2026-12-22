// ─────────────────────────────────────────────────
//  FreshGuard AI – Root build.gradle.kts
// ─────────────────────────────────────────────────

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// توجيه مخرجات البناء إلى مجلد build في جذر Flutter
val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()

rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
