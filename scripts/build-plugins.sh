#!/usr/bin/env bash
# Builds NineTwoFiveBanking, ClaimMe, ClaimMarket and ClaimMeRTP from source and installs their jars into server/plugins/.
#
# Sources are looked up in this order, per plugin:
#   1. $BANKING_SRC, $CLAIMME_SRC, $CLAIMMARKET_SRC, $CLAIMMERTP_SRC   (a path to a checkout)
#   2. a sibling checkout next to this repo: ../NineTwoFiveBanking, ../ClaimMe, ../ClaimMarket, ../ClaimMeRTP
#   3. a clone into .work/src/ from GitHub (needs access to the private repos)
#
# A plugin whose repo has no Gradle build yet is skipped with a notice, so this works while ClaimMeRTP is
# still empty. CLAIMME_EDITION in versions.env (or the environment) picks the premium or lite ClaimMe jar.
source "$(dirname "$0")/lib.sh"

GITHUB_BASE="${GITHUB_BASE:-https://github.com/NineTwoFiveDev}"
mkdir -p "$SERVER_DIR/plugins"

# find_source <RepoName> <ENV_VAR>: prints the checkout path to use.
find_source() {
  local repo="$1" var="$2"
  local from_env="${!var:-}"
  if [[ -n "$from_env" ]]; then echo "$from_env"; return; fi
  if [[ -d "$REPO_ROOT/../$repo/.git" ]]; then (cd "$REPO_ROOT/../$repo" && pwd); return; fi
  local dest="$REPO_ROOT/.work/src/$repo"
  if [[ -d "$dest/.git" ]]; then
    git -C "$dest" pull --ff-only --quiet >&2 || warn "could not update $dest; building what is there"
  else
    mkdir -p "$REPO_ROOT/.work/src"
    git clone --quiet "$GITHUB_BASE/$repo.git" "$dest" >&2 || return 1
  fi
  echo "$dest"
}

# install_jar <jar> <prefix>: replaces server/plugins/<prefix>*.jar with the given jar.
install_jar() {
  local jar="$1" prefix="$2"
  rm -f "$SERVER_DIR/plugins/$prefix"*.jar
  cp "$jar" "$SERVER_DIR/plugins/"
  echo "    installed $(basename "$jar")"
}

# build <RepoName> <ENV_VAR> <gradle task> <jar glob> <installed prefix> [libs dir, default build/libs]
build() {
  local repo="$1" var="$2" task="$3" glob="$4" prefix="$5" libs="${6:-build/libs}" src
  log "$repo"
  if ! src="$(find_source "$repo" "$var")"; then
    warn "$repo: no source found and the clone failed; skipping"
    return
  fi
  if [[ ! -x "$src/gradlew" ]]; then
    warn "$repo: $src has no Gradle build yet (plugin not written); skipping"
    return
  fi
  (cd "$src" && ./gradlew --quiet "$task")
  local jar
  # Newest matching jar, ignoring the thin/sources/javadoc jars the builds also produce.
  jar="$(ls -t "$src"/$libs/$glob 2>/dev/null | grep -Ev -- '-(thin|sources|javadoc)\.jar$' | head -n1 || true)"
  [[ -n "$jar" ]] || die "$repo: build finished but no jar matching $libs/$glob"
  install_jar "$jar" "$prefix"
}

# The economy first: ClaimMe Premium and ClaimMarket need it for prices, upkeep and trading.
build NineTwoFiveBanking BANKING_SRC :plugin:shadowJar 'NineTwoFiveBanking-*.jar' 'NineTwoFiveBanking-' plugin/build/libs
case "${CLAIMME_EDITION}" in
  premium) build ClaimMe CLAIMME_SRC premiumJar 'ClaimMe-Premium-*.jar' 'ClaimMe-' ;;
  lite)    build ClaimMe CLAIMME_SRC liteJar 'ClaimMe-Lite-*.jar' 'ClaimMe-' ;;
  *) die "CLAIMME_EDITION must be premium or lite, not $CLAIMME_EDITION" ;;
esac
build ClaimMarket CLAIMMARKET_SRC shadowJar 'ClaimMarket-*.jar' 'ClaimMarket-'
# ClaimMeRTP has no build yet. `build` is the safe guess for a single-jar Gradle plugin; adjust the task and
# jar name here once the repo exists (e.g. shadowJar).
build ClaimMeRTP CLAIMMERTP_SRC build 'ClaimMeRTP*.jar' 'ClaimMeRTP'
