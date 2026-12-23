#!/usr/bin/env bash
set -euo pipefail

# Configure GitHub secrets and register a repo with Pi auto-deploy / Playstore sync.
# Run on pi@raspberrypi (or with GH CLI authenticated and keystore access).

usage() {
  cat << 'HELP_EOF'
Usage: bootstrap-repo.sh --repo <owner/name> --dir <pi-path> [options]

Options:
  --repo <owner/name>         GitHub repository (e.g. efarrer/my-app)
  --dir <path>                Authoritative repo path on Raspberry Pi
  --branch <name>             Default branch (default: main)
  --service-cmd <cmd>         Pi deploy command (e.g. "make check && make deploy")
  --slug <slug>               Personal Playstore app slug (registers Android APK sync)
  --playstore-secrets         Upload PLAYSTORE_KEYSTORE_* secrets from /media/thumbdrive/personal-playstore-keystore
HELP_EOF
}

REPO=""
REPO_DIR=""
BRANCH="main"
SERVICE_CMD=""
SLUG=""
SET_PLAYSTORE="false"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --repo) REPO="$2"; shift 2 ;;
    --dir) REPO_DIR="$2"; shift 2 ;;
    --branch) BRANCH="$2"; shift 2 ;;
    --service-cmd) SERVICE_CMD="$2"; shift 2 ;;
    --slug) SLUG="$2"; shift 2 ;;
    --playstore-secrets) SET_PLAYSTORE="true"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage; exit 1 ;;
  esac
done

[[ -n "$REPO" && -n "$REPO_DIR" ]] || { usage; exit 1; }

if [[ -n "${SHARED_DEPS_TOKEN:-}" ]]; then
  printf '%s' "$SHARED_DEPS_TOKEN" | gh secret set SHARED_DEPS_TOKEN -R "$REPO"
  echo "✓ Set SHARED_DEPS_TOKEN on $REPO"
fi

if [[ "$SET_PLAYSTORE" == "true" ]]; then
  KS="/media/thumbdrive/personal-playstore-keystore/personal-playstore.jks"
  PROPS="/media/thumbdrive/personal-playstore-keystore/keystore.properties"
  eval "$(python3 - "$PROPS" <<'PY'
import shlex, sys
vals = {}
with open(sys.argv[1], "r", encoding="utf-8") as f:
    for line in f:
        line = line.strip()
        if line and not line.startswith("#") and "=" in line:
            k, v = line.split("=", 1)
            vals[k.strip()] = v.strip()
print(f"SP={shlex.quote(vals['storePassword'])}")
print(f"KA={shlex.quote(vals['keyAlias'])}")
print(f"KP={shlex.quote(vals['keyPassword'])}")
PY
)"
  base64 -w0 "$KS" | gh secret set PLAYSTORE_KEYSTORE_B64 -R "$REPO"
  printf '%s' "$SP" | gh secret set PLAYSTORE_KEYSTORE_PASSWORD -R "$REPO"
  printf '%s' "$KA" | gh secret set PLAYSTORE_KEY_ALIAS -R "$REPO"
  printf '%s' "$KP" | gh secret set PLAYSTORE_KEY_PASSWORD -R "$REPO"
  echo "✓ Set PLAYSTORE_KEYSTORE_* secrets on $REPO"
fi

CFG="/home/pi/.config/pi-autodeploy/config.json"
if [[ -f "$CFG" ]]; then
  python3 - "$CFG" "$REPO" "$REPO_DIR" "$BRANCH" "$SERVICE_CMD" "$SLUG" <<'PY'
import json, os, sys
cfg_path, repo, repo_dir, branch, svc_cmd, slug = sys.argv[1:7]
name = repo.split("/")[-1]
with open(cfg_path, "r", encoding="utf-8") as f:
    cfg = json.load(f)

if svc_cmd:
    svcs = [s for s in cfg.get("services", []) if s.get("repo") != repo]
    svcs.append({"name": name, "repo": repo, "dir": repo_dir, "branch": branch, "deploy_cmd": svc_cmd})
    cfg["services"] = svcs

if slug:
    apps = [a for a in cfg.get("android_apps", []) if a.get("slug") != slug]
    apps.append({"slug": slug, "repo": repo, "dir": repo_dir})
    cfg["android_apps"] = apps

tmp = cfg_path + ".tmp"
with open(tmp, "w", encoding="utf-8") as f:
    json.dump(cfg, f, indent=2)
    f.write("\n")
os.replace(tmp, cfg_path)
print(f"✓ Registered {repo} in {cfg_path}")
PY
fi
