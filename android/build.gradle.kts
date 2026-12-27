allprojects {
    // Resolve Android and JVM dependencies for the app and its subprojects.
    repositories {
        google()
        mavenCentral()
    }
}

// Put Gradle output under Flutter's root build directory.
val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    // Give each subproject its own output directory inside the shared root.
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    // Configure :app before projects that depend on its build settings.
    project.evaluationDependsOn(":app")
}

// The clean task removes build output rather than project source.
tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
