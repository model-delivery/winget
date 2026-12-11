# winget package for Model Delivery

Writes and submits the [winget](https://learn.microsoft.com/windows/package-manager/)
package for [`modelctl`](https://github.com/model-delivery/registry), a
self-hosted registry and Hugging Face mirror for AI models and datasets.

The package itself lives in Microsoft's catalogue,
[microsoft/winget-pkgs](https://github.com/microsoft/winget-pkgs), as
`ModelDelivery.modelctl`. This repository holds the script that writes its
manifest and the workflow that sends each new version there.

**Status: not submitted yet.** Once the first version is accepted:

```powershell
winget install ModelDelivery.modelctl
```

Until then, on Windows use [Scoop](https://github.com/model-delivery/scoop-bucket)
or a [release archive](https://github.com/model-delivery/registry/releases).

## What the package installs

The binary from the registry's release archives, for 64-bit Intel/AMD and
ARM, checked against the SHA-256 in that release's `checksums.txt`. winget
adds a `modelctl` command. Nothing else is installed.

## How it stays current

A scheduled workflow asks GitHub for the registry's latest release. When
the manifest committed here is behind, it writes the manifest for that
version, validates it, installs from it with winget on Windows and runs
it, opens a pull request on `microsoft/winget-pkgs`, and commits the
manifest here as the record of what was sent. Microsoft's maintainers and
checks then decide when the version appears in winget.

Sending needs a variable and a token; see the top of
`.github/workflows/schedule.yaml`.

## Working here

```bash
task check             # the script's test; no network, no winget
task update -- 0.6.0   # write the manifest for a released version
task winget -- 0.6.0   # validate, install and run it (Windows, administrator)
```

## Licence

Apache License 2.0. Copyright 2026 Spectrum Labs LLC.
