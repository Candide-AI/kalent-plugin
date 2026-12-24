#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
out="${1:-"$root/dist/kalent-plugin.zip"}"
mkdir -p "$(dirname "$out")"
rm -f "$out"
(
  cd "$root"
  zip -r "$out" . \
    -x './.git/*' \
    -x './.git/***' \
    -x './.github/*' \
    -x './.github/***' \
    -x './dist/*' \
    -x './dist/***' \
    -x '*.zip'
)

# OpenAI requires the OAuth endpoints on the server entry. The Agent Plugins 1.0.0
# schema rejects that key, so it is added to the ZIP only and not to the repo file.
staging="$(mktemp -d)"
trap 'rm -r "$staging"' EXIT
jq '.mcpServers.kalent.extensions = {
  "com.openai": {
    auth: {
      type: "oauth",
      authorizationUrl: "https://app.kalent.ai/api/oauth/authorize",
      tokenUrl: "https://app.kalent.ai/api/oauth/token",
      registrationUrl: "https://app.kalent.ai/api/oauth/register",
      client: { mode: "dcr" }
    }
  }
}' "$root/mcp.json" > "$staging/mcp.json"
(cd "$staging" && zip "$out" mcp.json)

zipinfo -1 "$out" | grep -qx 'plugin.json'
unzip -p "$out" mcp.json | jq -e '.mcpServers.kalent.extensions["com.openai"].auth.type == "oauth"' > /dev/null
echo "$out"
