val kotlin_version = "1.9.24"

plugins {
    id("org.jetbrains.kotlin.android") apply false
    id("com.android.application") apply false
    id("com.android.library") apply false
    id("com.google.gms.google-services") apply false
}


buildscript {
    extra.set("flutter", mapOf("source" to "local"))
}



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

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
