#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
xcrun swiftc -O Strata/{Landscape,Atmosphere,Export}.swift Tests/Checks.swift -o "$work/check"
"$work/check"
