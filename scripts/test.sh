#!/usr/bin/env bash
# Checks scripts/update.sh without the network: it writes the manifest from
# a saved checksums.txt, and refuses input it cannot use.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }

export CHECKSUMS="$root/scripts/testdata/checksums.txt"
export OUT="$tmp"
id="ModelDelivery.modelctl"
made="$tmp/manifests/m/ModelDelivery/modelctl"

# A leading v is accepted. The three files winget-pkgs asks for are
# written, each naming the package and the version, and each platform has
# its own archive, checksum (upper case) and path to the program.
"$root/scripts/update.sh" v0.5.0 > /dev/null
dir="$made/0.5.0"
for file in "$id.yaml" "$id.installer.yaml" "$id.locale.en-US.yaml"; do
  [ -f "$dir/$file" ] || fail "missing $file"
  grep -qx "PackageIdentifier: $id" "$dir/$file" || fail "$file does not name the package"
  grep -qx "PackageVersion: 0.5.0" "$dir/$file" || fail "$file does not name the version"
done
for arch in amd64 arm64; do
  archive="modelctl_0.5.0_windows_${arch}.zip"
  want="$(awk -v f="$archive" '$2 == f { print toupper($1) }' "$CHECKSUMS")"
  grep -qx "  InstallerUrl: https://github.com/model-delivery/registry/releases/download/v0.5.0/$archive" "$dir/$id.installer.yaml" \
    || fail "no download address for $arch"
  grep -qx "  InstallerSha256: $want" "$dir/$id.installer.yaml" || fail "wrong checksum for $arch"
  grep -qxF "  - RelativeFilePath: modelctl_0.5.0_windows_${arch}\\modelctl.exe" "$dir/$id.installer.yaml" \
    || fail "wrong path to the program for $arch"
done

# Writing another version replaces the first: one version is kept.
cp "$CHECKSUMS" "$tmp/sums"
sed 's/_0\.5\.0_/_0.5.1_/' "$tmp/sums" > "$tmp/sums-next"
CHECKSUMS="$tmp/sums-next" "$root/scripts/update.sh" 0.5.1 > /dev/null
[ -d "$made/0.5.1" ] || fail "did not write the next version"
[ ! -e "$made/0.5.0" ] || fail "kept the previous version"

# A version the checksums file does not cover fails.
if "$root/scripts/update.sh" 9.9.9 > /dev/null 2>&1; then fail "accepted a version with no checksums"; fi
[ ! -e "$made/9.9.9" ] || fail "wrote a manifest for a version with no checksums"

# Something that is not a version is refused.
if "$root/scripts/update.sh" 'latest' > /dev/null 2>&1; then fail "accepted a version that is not one"; fi

echo "ok"
