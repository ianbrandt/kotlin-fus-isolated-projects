// A separate build, so that the reproducer's own build has no project besides its subprojects.
rootProject.name = "count-timestamp-reads"

dependencyResolutionManagement {
    repositories {
        mavenCentral()
    }
}
