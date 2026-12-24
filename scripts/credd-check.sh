#!/usr/bin/env bash
# Check each secret sealed for tachyon-credd against the service it's for, and print
# only whether it works: who it is, and when it expires where the service says.
# It never prints, logs or writes a value: each one is unsealed into a variable,
# sent in a header read from a pipe (so it isn't in the process list), then unset.
#
# Run it as the swarm's user on the swarm host. From the laptop:
#   ssh desktop 'bash -s' < ~/homelab/scripts/credd-check.sh
set -uo pipefail

D="$HOME/.config/tachyon/credd"
MAGNON_URL="${MAGNON_URL:-https://nightly.fambam-rockland.com}"
fails=0

ok()  { printf '  %-18s ok    %s\n' "$1" "$2"; }
bad() { printf '  %-18s FAIL  %s\n' "$1" "$2"; fails=$((fails + 1)); }
unseal() { systemd-creds --user decrypt --name="$1" "$D/$1.cred" - 2>/dev/null; }
b64url() { openssl base64 -A | tr '+/' '-_' | tr -d '='; }

# get URL AUTH-HEADER-LINE [EXTRA-HEADER...]: sets $code, $body and $hdrs
get() {
  local url=$1 auth=$2 h
  shift 2
  h=$(mktemp)
  body=$(curl -sS -m 20 -D "$h" -H @<(printf '%s\n' "$auth") "$@" "$url" 2>&1)
  code=$(awk 'NR==1 {print $2}' "$h")
  hdrs=$(tr -d '\r' <"$h")
  rm -f "$h"
}
field() { grep -o "\"$1\": *\"[^\"]*\"" <<<"$body" | head -1 | sed 's/.*"\([^"]*\)"$/\1/'; }

# A GitHub token: who it is, and its expiry if it has one.
github_token() {
  local name=$1 t exp
  t=$(unseal "$name") || { bad "$name" "won't unseal"; return; }
  get https://api.github.com/user "Authorization: Bearer $t" -H "Accept: application/vnd.github+json"
  unset t
  if [[ $code == 200 ]]; then
    exp=$(grep -i '^github-authentication-token-expiration:' <<<"$hdrs" | cut -d' ' -f2-)
    ok "$name" "GitHub user $(field login)${exp:+, expires $exp}"
  else
    bad "$name" "GitHub said HTTP ${code:-no answer}: $(field message)"
  fi
}

# The GitHub App: sign a JWT with the key, then ask GitHub which App it is and where it's installed.
github_app() {
  local id now hdr pl sig jwt n
  id=$(unseal github-app-id) || { bad github-app-id "won't unseal"; return; }
  [[ $id =~ ^[0-9]+$ ]] || { bad github-app-id "isn't a number"; return; }
  unseal github-app-pem >/dev/null || { bad github-app-pem "won't unseal"; return; }
  now=$(date +%s)
  hdr=$(printf '{"alg":"RS256","typ":"JWT"}' | b64url)
  pl=$(printf '{"iat":%d,"exp":%d,"iss":"%s"}' $((now - 60)) $((now + 540)) "$id" | b64url)
  sig=$(printf '%s.%s' "$hdr" "$pl" | openssl dgst -sha256 -binary -sign <(unseal github-app-pem) 2>/dev/null | b64url)
  [[ -n $sig ]] || { bad github-app-pem "isn't a private key openssl can read"; return; }
  jwt="$hdr.$pl.$sig"
  get https://api.github.com/app "Authorization: Bearer $jwt" -H "Accept: application/vnd.github+json"
  if [[ $code != 200 ]]; then
    unset jwt
    bad "github-app-pem+id" "GitHub said HTTP ${code:-no answer}: $(field message)"
    return
  fi
  ok github-app-id "App $(field slug) (owner $(grep -o '"login": *"[^"]*"' <<<"$body" | head -1 | sed 's/.*"\([^"]*\)"$/\1/'))"
  get https://api.github.com/app/installations "Authorization: Bearer $jwt" -H "Accept: application/vnd.github+json"
  unset jwt
  n=$(grep -o '"account": *{' <<<"$body" | wc -l)
  ok github-app-pem "key signs for that App; installed on $n account(s)"
}

magnon() {
  local t
  t=$(unseal magnon-token) || { bad magnon-token "won't unseal"; return; }
  get "$MAGNON_URL/magnon/api/v1/whoami" "Authorization: Bearer $t"
  unset t
  if [[ $code == 200 ]]; then
    ok magnon-token "$MAGNON_URL accepts it ($(field handle || true))"
  else
    bad magnon-token "$MAGNON_URL said HTTP ${code:-no answer}"
  fi
}

# The Claude setup-token: ask the API for its model list, which costs nothing.
claude() {
  local t
  t=$(unseal claude-token) || { bad claude-token "won't unseal"; return; }
  get https://api.anthropic.com/v1/models "Authorization: Bearer $t" \
    -H "anthropic-version: 2023-06-01" -H "anthropic-beta: oauth-2025-04-20"
  unset t
  case $code in
    200) ok claude-token "Anthropic API accepts it" ;;
    401) bad claude-token "Anthropic API says it's invalid or expired: make a new one with claude setup-token" ;;
    *) printf '  %-18s ?     Anthropic API said HTTP %s (%s); not conclusive\n' claude-token "${code:-no answer}" "$(field message)" ;;
  esac
}

echo "== tachyon-credd secrets on $(hostname)"
for n in claude-token github-app-pem github-app-id fork-pat magnon-token upstream-gh-token git-read-pat; do
  [[ -s $D/$n.cred ]] || bad "$n" "no $D/$n.cred"
done
claude
github_app
github_token fork-pat
github_token git-read-pat
github_token upstream-gh-token
magnon
echo "== $fails failed"
exit $((fails > 0))
