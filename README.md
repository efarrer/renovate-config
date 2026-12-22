# renovate-config

Shared [Renovate](https://docs.renovatebot.com/) preset for `efarrer` repositories.

## Usage

Add a `renovate.json` to any repository:

```json
{
  "$schema": "https://docs.renovatebot.com/renovate-schema.json",
  "extends": ["github>efarrer/renovate-config"]
}
```

## Defaults

- **Schedule:** Weekly (`America/Denver`)
- **Supply-chain cooldown:** `minimumReleaseAge: "7 days"`
- **Grouping:** Minor/patch updates grouped into one PR (`non-major updates`); GitHub Actions grouped separately (`github-actions`); major updates kept isolated.
- **Auto-merge:** Disabled globally by default (`automerge: false`). Flip `automerge` to `true` in `default.json` once required CI checks are enabled.
- **Private internal Go modules:** `github.com/efarrer/*` modules are excluded from automatic Go datasource polling to prevent lookup errors on private shared repos.
