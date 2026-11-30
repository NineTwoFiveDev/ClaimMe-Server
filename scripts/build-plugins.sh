#!/usr/bin/env bash
# Builds NineTwoFivePermissions, NineTwoFiveBanking, NineTwoFiveBasics, ClaimMe, ClaimMarket and ClaimMeRTP from
# source and installs their jars into server/plugins/.
#
# Sources are looked up in this order, per plugin:
#   1. $PERMISSIONS_SRC, $BANKING_SRC, $BASICS_SRC, $CLAIMME_SRC, $CLAIMMARKET_SRC, $CLAIMMERTP_SRC
#      (a path to a checkout)
#   2. a sibling checkout next to this repo: ../NineTwoFivePermissions, ../NineTwoFiveBanking, ../NineTwoFiveBasics,
#      ../ClaimMe, ../ClaimMarket, ../ClaimMeRTP
#   3. a clone into .work/src/ from GitHub (needs access to the private repos)
#
# A repo can have alternative names separated by |, tried in order: NineTwoFiveBanking was first created as
# NoneTwoFiveBanking, so both names work for the sibling checkout and the clone until the rename settles.
#
# A plugin whose repo has no Gradle build yet is skipped with a notice, so this works while ClaimMeRTP is
# still empty. CLAIMME_EDITION in versions.env (or the environment) picks the premium or lite ClaimMe jar.
source "$(dirname "$0")/lib.sh"

GITHUB_BASE="${GITHUB_BASE:-https://github.com/NineTwoFiveDev}"
mkdir -p "$SERVER_DIR/plugins"

# find_source <Name[|OtherName...]> <ENV_VAR>: prints the checkout path to use.
find_source() {
  local names="$1" var="$2" repo
  local from_env="${!var:-}"
  if [[ -n "$from_env" ]]; then echo "$from_env"; return; fi
  IFS='|' read -ra repos <<< "$names"
  for repo in "${repos[@]}"; do
    if [[ -d "$REPO_ROOT/../$repo/.git" ]]; then (cd "$REPO_ROOT/../$repo" && pwd); return; fi
  done
  # The clone always lives under the first name, whichever name it was cloned from.
  local dest="$REPO_ROOT/.work/src/${repos[0]}"
  if [[ -d "$dest/.git" ]]; then
    git -C "$dest" pull --ff-only --quiet >&2 || warn "could not update $dest; building what is there"
    echo "$dest"
    return
  fi
  mkdir -p "$REPO_ROOT/.work/src"
  for repo in "${repos[@]}"; do
    if git clone --quiet "$GITHUB_BASE/$repo.git" "$dest" >&2; then echo "$dest"; return; fi
  done
  return 1
}

# install_jar <jar> <prefix>: replaces server/plugins/<prefix>*.jar with the given jar.
install_jar() {
  local jar="$1" prefix="$2"
  rm -f "$SERVER_DIR/plugins/$prefix"*.jar
  cp "$jar" "$SERVER_DIR/plugins/"
  echo "    installed $(basename "$jar")"
}

# build <RepoName[|OtherName]> <ENV_VAR> <gradle task> <jar glob> <installed prefix> [libs dir, default build/libs]
build() {
  local names="$1" var="$2" task="$3" glob="$4" prefix="$5" libs="${6:-build/libs}" src
  local repo="${names%%|*}"
  log "$repo"
  if ! src="$(find_source "$names" "$var")"; then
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

# Permissions and the economy first: Basics, ClaimMe and ClaimMarket read limits, prefixes and balances from them.
# The [0-9] keeps the thin NineTwoFivePermissions-API jar from matching.
build NineTwoFivePermissions PERMISSIONS_SRC :plugin:shadowJar 'NineTwoFivePermissions-[0-9]*.jar' \
  'NineTwoFivePermissions-' plugin/build/libs
build 'NineTwoFiveBanking|NoneTwoFiveBanking' BANKING_SRC :plugin:shadowJar 'NineTwoFiveBanking-*.jar' \
  'NineTwoFiveBanking-' plugin/build/libs
build NineTwoFiveBasics BASICS_SRC shadowJar 'NineTwoFiveBasics-*.jar' 'NineTwoFiveBasics-'
case "${CLAIMME_EDITION}" in
  premium) build ClaimMe CLAIMME_SRC premiumJar 'ClaimMe-Premium-*.jar' 'ClaimMe-' ;;
  lite)    build ClaimMe CLAIMME_SRC liteJar 'ClaimMe-Lite-*.jar' 'ClaimMe-' ;;
  *) die "CLAIMME_EDITION must be premium or lite, not $CLAIMME_EDITION" ;;
esac
build ClaimMarket CLAIMMARKET_SRC shadowJar 'ClaimMarket-*.jar' 'ClaimMarket-'
# ClaimMeRTP has no build yet. `build` is the safe guess for a single-jar Gradle plugin; adjust the task and
# jar name here once the repo exists (e.g. shadowJar).
build ClaimMeRTP CLAIMMERTP_SRC build 'ClaimMeRTP*.jar' 'ClaimMeRTP'
