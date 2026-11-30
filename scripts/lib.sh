# Shared helpers for the scripts in this folder. Sourced, not run.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SERVER_DIR="${SERVER_DIR:-$REPO_ROOT/server}"
# shellcheck source=../versions.env
source "$REPO_ROOT/versions.env"

log()  { printf '\033[1;36m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mwarn:\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d' ' -f1
  else shasum -a 256 "$1" | cut -d' ' -f1; fi
}

# download <url> <dest> <sha256>: skips the download when dest already has the right hash.
download() {
  local url="$1" dest="$2" sha="$3"
  if [[ -f "$dest" && "$(sha256_of "$dest")" == "$sha" ]]; then
    echo "    up to date: $(basename "$dest")"
    return
  fi
  echo "    downloading $(basename "$dest")"
  curl -fsSL --retry 3 -o "$dest.part" "$url"
  local got; got="$(sha256_of "$dest.part")"
  if [[ "$got" != "$sha" ]]; then
    rm -f "$dest.part"
    die "checksum mismatch for $(basename "$dest"): expected $sha, got $got"
  fi
  mv "$dest.part" "$dest"
}

# java_major [java]: prints the major version of the given (or PATH) java, e.g. 21.
java_major() {
  "${1:-java}" -version 2>&1 | awk -F'"' '/version/ { split($2, v, "."); print (v[1] == "1" ? v[2] : v[1]); exit }'
}
