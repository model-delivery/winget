# CLAUDE.md

Context for AI assistants working in this repository.

Writes the winget manifest for the Model Delivery registry
(<https://github.com/model-delivery/registry>) and sends each new version
to `microsoft/winget-pkgs` as `ModelDelivery.modelctl`. Read `README.md`
first.

- **The manifest is written by `scripts/update.sh`**, never by hand. The
  `manifests/` folder committed here is the last version sent, and nothing
  else: the schedule compares it with the registry's latest release to
  decide whether to send. It is absent until the first version is sent.
- **The manifest installs release archives only**, each checked against the
  SHA-256 in the release's own `checksums.txt`.
- **Nothing is sent until it installs.** `schedule.yaml` runs `quality.yaml`
  on the new manifest (`winget validate`, a real `winget install` from it,
  then `modelctl version`) before it opens the pull request.
- **Sending is off unless the variable `WINGET_SUBMIT` is `true`.** The
  pull request is opened with the secret `WINGET_TOKEN`. That token is the
  only secret here; do not print it, and do not use it for anything else.
- **Not yet proven on a runner:** that `windows-2025` ships winget and lets
  a local manifest be installed, and the `wingetcreate submit` step. The
  manifest for 0.6.0 passed `winget validate` on a workstation. Remove this
  note when the first scheduled submission has worked.
- `task check` must pass before a commit; it needs no network and no
  winget.
- Workflows are named for their trigger (`pull-request.yaml`, `merge.yaml`,
  `schedule.yaml`); the checks live once, in `quality.yaml`. Actions are
  pinned by commit SHA.
- This repository is public. Nothing about private repositories, hosting
  or company setup goes into it.
