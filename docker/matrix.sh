#!/usr/bin/env bash
# Runs run.sh in a container for every compiler of the version table in README.md.
# usage: docker/matrix.sh [version ...]    (default: all)
set -u
root=$(cd "$(dirname "$0")/.." && pwd)
p=intel-oneapi-compiler-fortran
declare -A ifx=(
    [2023.1.0]="$p-2023.1.0=2023.1.0-46305"
    [2024.0.2]="$p-2024.0=2024.0.2-49895"
    [2024.2.0]="$p-2024.2=2024.2.0-981"
    [2025.2.1]="$p-2025.2=2025.2.1-7"
    [2025.3.0]="$p-2025.3=2025.3.0-639"
    [2026.2.1]="$p-2026.2=2026.2.1-990"
)
versions=("$@")
[[ $# -gt 0 ]] || versions=(2023.1.0 2024.0.2 2024.2.0 2025.2.1 2025.3.0 2026.2.1 gcc-10.2.0 gcc-13.2.0 gcc-15.2.0)

for v in "${versions[@]}"; do
    echo "=================== $v"
    if [[ $v == gcc-* ]]; then
        # run.sh passes -ipo, which gfortran spells -flto
        docker run --rm -v "$root:/src:ro" "gcc:${v#gcc-}" bash -c \
            'printf "#!/bin/sh\nfor a; do shift; [ \"\$a\" = -ipo ] && a=-flto; set -- \"\$@\" \"\$a\"; done\nexec gfortran \"\$@\"\n" >/tmp/fc; chmod +x /tmp/fc; /src/run.sh /tmp/fc'
    else
        docker build -q --build-arg PKG="${ifx[$v]}" -t "ifx-repro:$v" "$root/docker" >/dev/null || { echo "BUILD FAILED"; continue; }
        # run twice, as the README tables do
        for _ in 1 2; do docker run --rm -v "$root:/src:ro" "ifx-repro:$v" /src/run.sh ifx; done
    fi
done
