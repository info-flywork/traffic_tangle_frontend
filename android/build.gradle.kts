allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

// Eski Flutter eklentileri (ör. app_settings 5.x) kendini android-33 ile derliyor ama bağımlılıkları (androidx) 34+
// istiyor → eklentiler en az android-36 ile derlenir. Yayın davranışı değişmez (targetSdk aynı).
subprojects {
    val raise = {
        extensions.findByType(com.android.build.api.dsl.LibraryExtension::class.java)?.let { ext ->
            if ((ext.compileSdk ?: 0) < 36) ext.compileSdk = 36
        }
    }
    if (state.executed) raise() else afterEvaluate { raise() }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
