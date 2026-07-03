allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// BLE_TRACKER_BUILD_DIR lets a machine redirect build output elsewhere if the
// default location (project_root/build) has a persistent file-lock issue —
// e.g. a folder under sync/AV scanning that won't release build artifacts.
// Unset on any other machine, so this has no effect by default.
val buildDirOverride: String? = System.getenv("BLE_TRACKER_BUILD_DIR")
val newBuildDir: Directory =
    if (buildDirOverride != null) {
        rootProject.layout.projectDirectory.dir(buildDirOverride)
    } else {
        rootProject.layout.buildDirectory
            .dir("../../build")
            .get()
    }
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
