#!/usr/bin/env bash
# Moves versions.env to the newest stable Paper build of MINECRAFT_VERSION (or of the version given).
#
#   scripts/update-paper.sh          newest build of the current MINECRAFT_VERSION
#   scripts/update-paper.sh 26.3     switch Minecraft version (also set JAVA_VERSION=25 for 26.x)
source "$(dirname "$0")/lib.sh"

version="${1:-$MINECRAFT_VERSION}"
json="$(curl -fsSL "https://fill.papermc.io/v3/projects/paper/versions/$version/builds/latest")" \
  || die "Paper has no builds for $version"
build="$(printf '%s' "$json" | grep -o '"id":[0-9]*' | head -n1 | cut -d: -f2)"
channel="$(printf '%s' "$json" | grep -o '"channel":"[A-Z]*"' | head -n1 | cut -d'"' -f4)"
sha="$(printf '%s' "$json" | grep -o '"sha256":"[0-9a-f]*"' | head -n1 | cut -d'"' -f4)"
[[ -n "$build" && -n "$sha" ]] || die "could not read the build info from the Paper API"
[[ "$channel" == STABLE ]] || warn "latest $version build is $channel, not STABLE"

sed -i.bak \
  -e "s/^MINECRAFT_VERSION=.*/MINECRAFT_VERSION=$version/" \
  -e "s/^PAPER_BUILD=.*/PAPER_BUILD=$build/" \
  -e "s/^PAPER_SHA256=.*/PAPER_SHA256=$sha/" \
  "$REPO_ROOT/versions.env"
rm -f "$REPO_ROOT/versions.env.bak"
log "versions.env -> Paper $version build $build. Run scripts/setup.sh --skip-build to download it."
