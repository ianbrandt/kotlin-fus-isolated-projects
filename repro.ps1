# Runs `help` six times with Isolated Projects on, and prints the .kotlin-profile files each build
# writes. The statistics go to a temporary directory, not to the Gradle user home.
# Usage: repro.ps1 [files] [Gradle arguments]. With [files], the directory first gets that many
# .kotlin-profile, .profile, and .finish-profile files, as it has after many builds.
param([int]$Files = 0)
$ErrorActionPreference = 'Stop'
$gradleArguments = $args

# $IsWindows is not defined in Windows PowerShell 5.1.
$gradlew = Join-Path $PSScriptRoot $(if ($env:OS -eq 'Windows_NT') { 'gradlew.bat' } else { 'gradlew' })
$stats = Join-Path ([IO.Path]::GetTempPath()) ([Guid]::NewGuid())
New-Item -ItemType Directory $stats | Out-Null
function Invoke-Build {
    & $gradlew -p $PSScriptRoot help -q '-Dorg.gradle.isolated-projects=true' `
        "-Pkotlin.session.logger.root.path=$stats" @gradleArguments | Out-Null
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}
function Get-ProfileFiles { @(Get-ChildItem $dir -Filter '*.kotlin-profile' | ForEach-Object { $_.FullName }) }

Invoke-Build   # starts the Gradle daemon and stores the configuration cache entry
$dir = Join-Path $stats 'kotlin-profile'
foreach ($n in 1..$Files) {
    if ($Files -eq 0) { break }
    $id = [Guid]::NewGuid()
    Set-Content (Join-Path $dir "$id-$id.kotlin-profile") "Build: $id"
    New-Item (Join-Path $dir "$id.profile") | Out-Null
    New-Item (Join-Path $dir "$id.finish-profile") | Out-Null
}

foreach ($i in 1..6) {
    $before = Get-ProfileFiles
    $timer = [Diagnostics.Stopwatch]::StartNew()
    Invoke-Build
    $seconds = $timer.Elapsed.TotalSeconds.ToString('0.00', [Globalization.CultureInfo]::InvariantCulture)
    $written = @(Get-ProfileFiles | Where-Object { $before -notcontains $_ })
    $counts = $written | ForEach-Object { (Select-String -Path $_ -Pattern '^NUMBER_OF_SUBPROJECTS=(\d+)').Matches.Groups[1].Value } |
        Sort-Object { [int]$_ }
    "Build ${i}: $seconds s, .kotlin-profile files written: $($written.Count), NUMBER_OF_SUBPROJECTS in each: $counts"
}
