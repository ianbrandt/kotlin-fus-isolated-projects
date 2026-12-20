#!/usr/bin/env bash
# Runs `help` six times with Isolated Projects on, and prints the .kotlin-profile files each build
# writes. The statistics go to a temporary directory, not to the Gradle user home.
# Usage: repro.sh [files] [Gradle arguments]. With [files], the directory first gets that many
# .kotlin-profile, .profile, and .finish-profile files, as it has after many builds.
set -euo pipefail
cd "$(dirname "$0")"

fill=${1:-0}
shift || true
stats=$(mktemp -d)
build() {
    ./gradlew help -q -Dorg.gradle.isolated-projects=true \
        -Pkotlin.session.logger.root.path="$stats" "$@" > /dev/null
}
TIMEFORMAT=%2R   # `time` prints the elapsed seconds only
exec 3>&2

build "$@"   # starts the Gradle daemon and stores the configuration cache entry
dir=$stats/kotlin-profile
for _ in $(seq 1 "$fill"); do
    id=$(uuidgen | tr 'A-Z' 'a-z')
    echo "Build: $id" > "$dir/$id-$id.kotlin-profile"
    : > "$dir/$id.profile"
    : > "$dir/$id.finish-profile"
done

for i in 1 2 3 4 5 6; do
    touch "$stats/marker"
    sleep 1   # so that the files of this build are newer than the marker
    seconds=$( { time build "$@" 2>&3; } 2>&1 )
    files=$(find "$dir" -name '*.kotlin-profile' -newer "$stats/marker")
    counts=$(echo "$files" | xargs grep -h '^NUMBER_OF_SUBPROJECTS=' | cut -d= -f2 | sort -n | xargs)
    echo "Build $i: $seconds s, .kotlin-profile files written: $(echo "$files" | grep -c .), NUMBER_OF_SUBPROJECTS in each: $counts"
done
