allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

// Third-party plugins may declare a compileSdk older than the app's. Newer
// AndroidX dependencies (e.g. androidx.window 1.2.0) require compileSdk 34+,
// so raise any plugin module below the app's 36 to keep AAR metadata checks green.
subprojects {
    val raiseCompileSdk = {
        val libraryExtension =
            extensions.findByType(com.android.build.api.dsl.LibraryExtension::class.java)
        if (libraryExtension != null && (libraryExtension.compileSdk ?: 0) < 36) {
            libraryExtension.compileSdk = 36
        }
    }
    // evaluationDependsOn can evaluate projects eagerly, so apply directly when
    // the project is already evaluated instead of registering a late callback.
    if (state.executed) {
        raiseCompileSdk()
    } else {
        afterEvaluate { raiseCompileSdk() }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
