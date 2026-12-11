# Validates a manifest folder with winget, installs from it, and runs the
# program. Needs Windows with winget, the network, and an administrator
# session (installing from a local manifest is a setting only an
# administrator can turn on). It removes modelctl again afterwards.
#
#   scripts/winget-check.ps1 manifests\m\ModelDelivery\modelctl\0.6.0
param([Parameter(Mandatory)][string]$Manifest)
$ErrorActionPreference = 'Stop'

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    throw "winget is not installed on this machine"
}
$Manifest = (Resolve-Path $Manifest).Path
$want = Split-Path -Leaf $Manifest

winget validate --manifest $Manifest
if ($LASTEXITCODE -ne 0) { throw "winget validate failed" }

winget settings --enable LocalManifestFiles
if ($LASTEXITCODE -ne 0) { throw "could not allow installing from a local manifest (not an administrator?)" }

winget install --manifest $Manifest --accept-source-agreements --accept-package-agreements --disable-interactivity
if ($LASTEXITCODE -ne 0) { throw "winget install failed" }
try {
    # winget puts a portable program's command in one of these folders and
    # adds it to PATH for new sessions only, so look for it directly.
    $links = @(
        (Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Links\modelctl.exe'),
        (Join-Path $env:ProgramFiles 'WinGet\Links\modelctl.exe')
    )
    $exe = $links | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $exe) { throw "winget installed the package but no modelctl command was found in: $($links -join ', ')" }
    $got = (& $exe version | Out-String).Trim()
    if ($got -notmatch [regex]::Escape($want)) {
        throw "modelctl version printed '$got', expected it to contain '$want'"
    }
    Write-Host "ok: installed modelctl $got"
}
finally {
    # Tidying up only: a failure to uninstall is not a failure of the package.
    winget uninstall --id ModelDelivery.modelctl --disable-interactivity | Out-Null
}
# The uninstall's exit code must not become this script's.
exit 0
