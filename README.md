# Kotlin Gradle Plugin Usage Statistics With Isolated Projects

Reproducer for [KT-75709](https://youtrack.jetbrains.com/issue/KT-75709): with Isolated Projects on, the Kotlin Gradle plugin writes its usage statistics several times at the end of a build. The build has 100 subprojects, set by `subprojectCount` in `gradle.properties`, that each apply `kotlin("jvm")` and nothing else. The subproject directories are not checked in: they are created under `subprojects/` in `settings.gradle.kts` when a build runs.

I came across this while upgrading a 500-subproject build to Kotlin 2.5.0: `help` took several seconds longer, and the extra time went away with `kotlin.internal.collectFUSMetrics=false`. Part of that time was in the sort fixed in [KT-91248](https://youtrack.jetbrains.com/issue/KT-91248). After each extra file, the `.kotlin-profile` files are sorted again, which is timed in "Time It With a Filled Directory" below.

Gradle 9.9.4 needs JDK 17 or newer. The statistics are written to a temporary directory, so `kotlin-profile` in the Gradle user home is not changed.

## Run It on macOS or Linux

```bash
./repro.sh
```

The script runs `help` once to store the configuration cache entry, then six more times, and prints a line for each of the six:

```
Build 1: 0.43 s, .kotlin-profile files written: 13, NUMBER_OF_SUBPROJECTS in each: 100 200 300 400 500 600 700 800 900 1000 1100 1200 1300
```

- One file with `NUMBER_OF_SUBPROJECTS=100` is expected.
- The number of files is the same for the six builds of one run and can differ between runs. Eight of my runs wrote 13 files per build and one wrote 12.
- Arguments after the first are passed to Gradle. With `./repro.sh 0 -Dorg.gradle.isolated-projects=false` or `./repro.sh 0 --max-workers=1`, each build writes one file.
- `./repro.sh 0 -PkotlinVersion=2.5.20-dev-7612` runs a Kotlin dev build in place of 2.5.0.

## Run It on Windows

```powershell
.\repro.ps1
```

`repro.ps1` runs the same steps as `repro.sh`, takes the same arguments, and prints the same lines. At a PowerShell prompt, quote a Gradle argument that contains a dot, as in `.\repro.ps1 0 '-PkotlinVersion=2.5.20-dev-7612'`.

## Time It With a Filled Directory

```bash
./repro.sh 900
```

The first argument is a number of `.kotlin-profile`, `.profile`, and `.finish-profile` files to add to the statistics directory before the six builds, as it has after many builds.

The times below are from a 12-core M2 Max w/ 64GB RAM. Each is the median of six builds. With Isolated Projects on, each build wrote 13 files.

| Kotlin | Isolated Projects | Empty directory | 900 files of each kind |
|---|---|---|---|
| 2.5.0 | on | 0.44 s | 1.04 s |
| 2.5.0 | off | 0.38 s | 0.54 s |
| 2.5.20-dev-7612 | on | 0.46 s | 0.97 s |
| 2.5.20-dev-7612 | off | 0.41 s | 0.43 s |

## Count the Timestamp Reads

On macOS or Linux:

```bash
./gradlew -p count-timestamp-reads run -q -Pkotlin.session.logger.root.path="$(mktemp -d)"
```

On Windows:

```powershell
.\gradlew.bat -p count-timestamp-reads run -q "-Pkotlin.session.logger.root.path=$env:TEMP\kotlin-fus"
```

`BuildSessionLogger.listProfileFiles` sorts the `.kotlin-profile` files with a comparator that calls `lastModified()`. `CountTimestampReads.kt` counts those calls for one such sort of 100, 1,000, and 10,000 files, and printed about 17,400 calls for 1,000 files. It is a separate build in `count-timestamp-reads`, so the reproducer's build has only its 100 subprojects.
