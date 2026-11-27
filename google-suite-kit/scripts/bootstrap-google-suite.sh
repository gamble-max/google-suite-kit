#!/usr/bin/env bash
set -euo pipefail

CHECK_ONLY=false
INSTALL_GWS=false
INSTALL_GWSCLI=false
INSTALL_COLAB=false
INSTALL_CHROME_MCP=false
CHROME_MODE="autoConnect"
ENABLE_PROJECT=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --check-only) CHECK_ONLY=true; shift ;;
    --install-gws) INSTALL_GWS=true; shift ;;
    --install-gwscli) INSTALL_GWSCLI=true; shift ;;
    --install-colab) INSTALL_COLAB=true; shift ;;
    --install-chrome-mcp) INSTALL_CHROME_MCP=true; shift ;;
    --chrome-mode) CHROME_MODE="$2"; shift 2 ;;
    --enable-workspace-apis) ENABLE_PROJECT="$2"; shift 2 ;;
    *) echo "Unknown arg: $1" >&2; exit 1 ;;
  esac
done

echo "=== Google Suite Environment Audit ==="
for cmd in node npm uv gcloud gws gwscli colab chrome-devtools-mcp; do
  if command -v "$cmd" >/dev/null 2>&1; then
    echo "  [OK] $cmd -> $(command -v "$cmd")"
  else
    echo "  [--] $cmd (not installed)"
  fi
done
echo "  gws client_secret.json: $([[ -f "$HOME/.config/gws/client_secret.json" ]] && echo true || echo false)"
echo "  gws credentials.enc:    $([[ -f "$HOME/.config/gws/credentials.enc" ]] && echo true || echo false)"
echo "  mcp_config.json:        $([[ -f "$HOME/.gemini/config/mcp_config.json" ]] && echo true || echo false)"

if [[ "$CHECK_ONLY" == "true" ]]; then
  exit 0
fi

if [[ "$INSTALL_GWS" == "true" ]]; then
  npm install -g @googleworkspace/cli
  mkdir -p "$HOME/.config/gws"
fi

if [[ "$INSTALL_GWSCLI" == "true" ]]; then
  curl -fsSL https://dl.google.com/workspace-cli/install.sh | bash
fi

if [[ "$INSTALL_COLAB" == "true" ]]; then
  uv tool install google-colab-cli
fi

if [[ "$INSTALL_CHROME_MCP" == "true" ]]; then
  npm install -g chrome-devtools-mcp@latest
  MODE_FLAG="--autoConnect"
  if [[ "$CHROME_MODE" == "zeroPopup" ]]; then
    MODE_FLAG="--browserUrl=http://127.0.0.1:9222"
  fi
  mkdir -p "$HOME/.gemini/config"
  echo "chrome-devtools-mcp installed. Add chrome_devtools with args [$MODE_FLAG] to $HOME/.gemini/config/mcp_config.json"
fi

if [[ -n "$ENABLE_PROJECT" ]]; then
  gcloud services enable \
    drive.googleapis.com gmail.googleapis.com docs.googleapis.com \
    sheets.googleapis.com slides.googleapis.com calendar-json.googleapis.com \
    tasks.googleapis.com people.googleapis.com forms.googleapis.com \
    script.googleapis.com meet.googleapis.com classroom.googleapis.com \
    --project="$ENABLE_PROJECT" --quiet
fi
