#!/usr/bin/env bash
# Prints the version of the manifest committed here, which is the last one
# sent to microsoft/winget-pkgs. Prints nothing when none has been sent.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
dir="$root/manifests/m/ModelDelivery/modelctl"
[ -d "$dir" ] || exit 0
ls "$dir" | head -n 1
