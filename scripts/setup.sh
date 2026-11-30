#!/usr/bin/env bash
# Prepares server/: downloads the pinned Paper jar and third-party plugins, builds the ClaimMe plugins,
# and copies the config templates from config/ (never overwriting files that already exist).
#
#   scripts/setup.sh                 everything
#   scripts/setup.sh --skip-build    downloads and configs only, no plugin builds
#   scripts/setup.sh --force-config  also overwrite existing configs with the templates in config/
source "$(dirname "$0")/lib.sh"

skip_build=false
force_config=false
for arg in "$@"; do
  case "$arg" in
    --skip-build) skip_build=true ;;
    --force-config) force_config=true ;;
    -h|--help) sed -n '2,8p' "$0"; exit 0 ;;
    *) die "unknown option: $arg" ;;
  esac
done

command -v curl >/dev/null || die "curl is required"
mkdir -p "$SERVER_DIR/plugins"

log "Paper $MINECRAFT_VERSION build $PAPER_BUILD"
download "https://fill-data.papermc.io/v1/objects/$PAPER_SHA256/paper-$MINECRAFT_VERSION-$PAPER_BUILD.jar" \
  "$SERVER_DIR/paper.jar" "$PAPER_SHA256"

log "Third-party plugins (plugins.lock)"
while read -r name sha url; do
  [[ -z "${name:-}" || "$name" == \#* ]] && continue
  # Drop older versions of the same plugin, e.g. PlaceholderAPI-2.11.6.jar when installing 2.11.7.
  base="${name%-*}"
  for old in "$SERVER_DIR/plugins/$base"-*.jar; do
    [[ -e "$old" && "$(basename "$old")" != "$name" && "$(basename "$old")" =~ ^$base-[0-9] ]] && rm -f "$old"
  done
  download "$url" "$SERVER_DIR/plugins/$name" "$sha"
done < "$REPO_ROOT/plugins.lock"

# Plugins our own builds replace. Only the jars go; their data folders stay in server/plugins/ so
# `/basics import essentials` can read EssentialsX's homes and warps.
for retired in Vault EssentialsX EssentialsXChat EssentialsXSpawn LuckPerms; do
  for jar in "$SERVER_DIR/plugins/$retired"-*.jar "$SERVER_DIR/plugins/$retired".jar; do
    [[ -e "$jar" ]] || continue
    # EssentialsX-*.jar also matches EssentialsXChat-*.jar; that is fine, it is retired too.
    rm -f "$jar"
    echo "    removed retired plugin $(basename "$jar")"
  done
done

if $skip_build; then
  log "Skipping plugin builds (--skip-build)"
else
  "$REPO_ROOT/scripts/build-plugins.sh"
fi

log "Config templates"
( cd "$REPO_ROOT/config" && find . -type f ! -name README.md ) | while read -r rel; do
  rel="${rel#./}"
  dest="$SERVER_DIR/$rel"
  if [[ -e "$dest" && "$force_config" != true ]]; then
    echo "    kept existing: $rel"
  else
    mkdir -p "$(dirname "$dest")"
    cp "$REPO_ROOT/config/$rel" "$dest"
    echo "    installed: $rel"
  fi
done

log "Done. Start the server with ./start.sh"
