pluginManagement {
    repositories {
        mavenCentral()
        gradlePluginPortal()
        // For Kotlin dev builds, such as -PkotlinVersion=2.5.20-dev-7612.
        maven("https://redirector.kotlinlang.org/maven/bootstrap")
    }
    plugins {
        kotlin("jvm") version providers.gradleProperty("kotlinVersion").get()
    }
}

dependencyResolutionManagement {
    repositories {
        mavenCentral()
        maven("https://redirector.kotlinlang.org/maven/bootstrap")
    }
}

rootProject.name = "kotlin-fus-isolated-projects"

// The subprojects are not checked in. Each one is a directory under subprojects/ with a build
// script that applies the Kotlin JVM plugin, written here when a build runs.
val subprojectCount = providers.gradleProperty("subprojectCount").get().toInt()
for (i in 1..subprojectCount) {
    val name = "p$i"
    val directory = file("subprojects/$name")
    directory.mkdirs()
    directory.resolve("build.gradle.kts").writeText("plugins {\n    kotlin(\"jvm\")\n}\n")
    include(name)
    project(":$name").projectDir = directory
}
