#!/bin/sh
set -eu
cd "$(dirname "$0")"
build=${BUILD_DIR:-build}
usage() {
    cat <<'HELP'
./cpu.sh build [PROFILE.hpp]
./cpu.sh test [PROFILE.hpp]
./cpu.sh prefix STOP [WORKERS]
./cpu.sh verify START [WIDTH [WORKERS [WINDOWS]]]
./cpu.sh join [WORKERS]
HELP
}
case ${1:-} in
    --help) [ "$#" -eq 1 ] || { usage >&2; exit 1; }; usage ;;
    build|test)
        [ "$#" -le 2 ] || { usage >&2; exit 1; }
        profile=${2-config/c9g-48xlarge.hpp}
        [ -f "$profile" ] || { echo "CPU profile not found: $profile" >&2; exit 1; }
        mkdir -p "$build"
        stage=$(mktemp -d "$build/stage.XXXXXX")
        trap 'rm -rf "$stage"' EXIT
        . ./tools/library.sh
        build_verifier "$stage" "$profile"
        if [ "$1" = test ]; then . ./tests/run.sh; fi
        mv -f "$stage/gilbreath-cpu" "$build/gilbreath-cpu" ;;
    prefix|verify|join)
        [ -x "$build/gilbreath-cpu" ] || { echo 'Run ./cpu.sh build first.' >&2; exit 1; }
        exec "$build/gilbreath-cpu" "$@" ;;
    *) usage >&2; exit 1 ;;
esac
