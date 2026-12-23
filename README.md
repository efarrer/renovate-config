# Shared Renovate, CI & Release Configuration (`efarrer`)

Central configuration and reusable workflows for `efarrer` projects:

- **`default.json`**: Shared Mend Renovate preset (`"extends": ["github>efarrer/renovate-config"]`):
  - Weekly schedule (`America/Denver`), `minimumReleaseAge: "7 days"`.
  - Grouped non-major `gomod`, `gradle`, and `github-actions` PRs with `automerge: true`.
  - Isolated `android-gradle-plugin` (`com.android.*`), `gradle-wrapper`, and major updates (`automerge: false`).
  - Ignores `github.com/efarrer/*` during Go module polling.
- **`.github/workflows/go-ci.yml`**: Reusable Go `vet` + `test` workflow (with optional `SHARED_DEPS_TOKEN`, `apt-packages`, `drop-replace`, `pre-test-cmd`).
- **`.github/workflows/android-ci-release.yml`**: Reusable Android/Wear unit test workflow that caches `~/.m2/repository` and, when `release-enabled: true` on `main`/`master`, builds, signs, verifies (`aapt2` + `apksigner`), and uploads APKs + `playstore-release.json` to the rolling **`latest-apk`** GitHub Release.
- **`bootstrap-repo.sh`**: Helper to configure `PLAYSTORE_KEYSTORE_*` / `SHARED_DEPS_TOKEN` GitHub secrets and register new repos in `/home/pi/.config/pi-autodeploy/config.json`.
