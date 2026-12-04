#!/usr/bin/env bash
# .NET SDK line from upstream's target framework (net10.0 -> 10.0.x), so a
# framework bump upstream needs no change here.
set -euo pipefail
framework=$(sed -n 's/^framework: *"\{0,1\}net\([0-9.]*\)"\{0,1\} *$/\1/p' "$1/build.yaml")
echo "dotnet=${framework}.x"
