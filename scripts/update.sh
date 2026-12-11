#!/usr/bin/env bash
# Writes the winget manifest for one released version of the registry, in
# the layout microsoft/winget-pkgs expects:
#
#   manifests/m/ModelDelivery/modelctl/<version>/
#
#   scripts/update.sh 0.6.0
#
# The checksums come from the release's own checksums.txt. Set CHECKSUMS to
# a local copy of that file to run without the network (the test does), and
# OUT to write under a directory other than this repository's.
set -euo pipefail

version="${1:?usage: scripts/update.sh <version, such as 0.6.0>}"
version="${version#v}"
case "$version" in
  *[!0-9.]* | "") echo "not a release version: $version" >&2; exit 2 ;;
esac

root="$(cd "$(dirname "$0")/.." && pwd)"
id="ModelDelivery.modelctl"
schema="1.10.0"
dir="${OUT:-$root}/manifests/m/ModelDelivery/modelctl/${version}"
base="https://github.com/model-delivery/registry/releases/download/v${version}"

sums="${CHECKSUMS:-}"
if [ -z "$sums" ]; then
  sums="$(mktemp)"
  trap 'rm -f "$sums"' EXIT
  curl -fsSL --retry 3 "$base/checksums.txt" -o "$sums"
fi

# The checksum of one platform's archive in upper case, as winget writes
# them, or a failure naming the archive.
sum() {
  local file="modelctl_${version}_$1.zip" found
  found="$(awk -v f="$file" '$2 == f { print $1 }' "$sums")"
  if ! printf '%s' "$found" | grep -Eq '^[0-9a-f]{64}$'; then
    echo "checksums.txt has no SHA-256 for $file" >&2
    exit 1
  fi
  printf '%s' "$found" | tr 'a-f' 'A-F'
}

amd64="$(sum windows_amd64)"
arm64="$(sum windows_arm64)"

# Only one version is kept here; winget-pkgs keeps the history.
rm -rf "$(dirname "$dir")"
mkdir -p "$dir"

cat > "$dir/$id.yaml" <<EOF
# yaml-language-server: \$schema=https://aka.ms/winget-manifest.version.${schema}.schema.json

PackageIdentifier: ${id}
PackageVersion: ${version}
DefaultLocale: en-US
ManifestType: version
ManifestVersion: ${schema}
EOF

# The archive holds one folder, named after itself, with modelctl.exe in it.
cat > "$dir/$id.installer.yaml" <<EOF
# yaml-language-server: \$schema=https://aka.ms/winget-manifest.installer.${schema}.schema.json

PackageIdentifier: ${id}
PackageVersion: ${version}
InstallerType: zip
NestedInstallerType: portable
Installers:
- Architecture: x64
  InstallerUrl: ${base}/modelctl_${version}_windows_amd64.zip
  InstallerSha256: ${amd64}
  NestedInstallerFiles:
  - RelativeFilePath: modelctl_${version}_windows_amd64\\modelctl.exe
    PortableCommandAlias: modelctl
- Architecture: arm64
  InstallerUrl: ${base}/modelctl_${version}_windows_arm64.zip
  InstallerSha256: ${arm64}
  NestedInstallerFiles:
  - RelativeFilePath: modelctl_${version}_windows_arm64\\modelctl.exe
    PortableCommandAlias: modelctl
ManifestType: installer
ManifestVersion: ${schema}
EOF

cat > "$dir/$id.locale.en-US.yaml" <<EOF
# yaml-language-server: \$schema=https://aka.ms/winget-manifest.defaultLocale.${schema}.schema.json

PackageIdentifier: ${id}
PackageVersion: ${version}
PackageLocale: en-US
Publisher: Model Delivery
PublisherUrl: https://model.delivery
PublisherSupportUrl: https://github.com/model-delivery/registry/issues
PackageName: modelctl
PackageUrl: https://github.com/model-delivery/registry
License: Apache-2.0
LicenseUrl: https://github.com/model-delivery/registry/blob/v${version}/LICENSE
ShortDescription: Self-hosted registry and Hugging Face mirror for AI models and datasets
Description: |-
  modelctl is the Model Delivery registry: one program that is both the server and its command line.
  It stores AI models and datasets on your own disk or in an S3-compatible bucket, mirrors repositories from Hugging Face, and serves them to Hugging Face clients through HF_ENDPOINT.
  Start it with "modelctl serve"; it prints an admin token on first start.
Moniker: modelctl
Tags:
- ai
- datasets
- huggingface
- llm
- mirror
- models
- registry
- self-hosted
ReleaseNotesUrl: https://github.com/model-delivery/registry/releases/tag/v${version}
ManifestType: defaultLocale
ManifestVersion: ${schema}
EOF

echo "wrote $dir"
