#!/usr/bin/env bash
# Reproduces the ifx -O3 -ipo failures. Exit status: the number of reproducers that still fail.
# usage: ./run.sh [fortran-compiler]    (default: ifx)
set -u
FC=${1:-ifx}
src=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work" || exit 99
"$FC" --version | head -1
failures=0

echo
echo "1. wrong code: transposed_store.f90 (both column sums must equal n)"
bad=0
for flags in "-O3" "-O3 -ipo"; do
    # shellcheck disable=SC2086
    "$FC" $flags "$src/transposed_store.f90" -o store || exit 99
    for n in 4 4096; do
        out=$(./store "$n" 2>/dev/null)
        rc=$?
        read -r first second _ <<<"$out"
        if [[ $rc -eq 0 && $first == "$n" && $second == "$n" ]]; then
            result="ok"
        elif [[ $rc -eq 0 ]]; then
            result="WRONG: column sums $first and $second"
            bad=1
        else
            result="CRASH: exit $rc"
            bad=1
        fi
        printf '   %-10s n = %-5s %s\n' "$flags" "$n" "$result"
    done
done
failures=$((failures + bad))

echo
echo "2. internal compiler error: ipo_ice.f90"
bad=0
for flags in "-O3" "-O3 -ipo"; do
    # shellcheck disable=SC2086
    if timeout -s KILL 120 "$FC" $flags -c "$src/ipo_ice.f90" -o ice.o >ice.log 2>&1; then
        result="compiles"
    else
        result="FAILS: $(grep -o 'Internal compiler error[^*]*' ice.log | head -1)"
        bad=1
    fi
    printf '   %-10s %s\n' "$flags" "$result"
done
failures=$((failures + bad))

echo
echo "$failures of 2 reproducers fail"
exit "$failures"
