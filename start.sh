#!/usr/bin/env bash
# Starts the Paper server in server/ with Aikar's G1GC flags.
#
#   MEMORY=6G ./start.sh     heap size (default 4G); Xms = Xmx as Paper recommends
#   RESTART=true ./start.sh  restart automatically after a crash or /restart, until stopped with Ctrl+C
#   EULA=true ./start.sh     accepts the Minecraft EULA (https://aka.ms/MinecraftEULA) on first start
#   JAVA=/path/to/java       Java binary to use (default: java on PATH)
source "$(dirname "$0")/scripts/lib.sh"

MEMORY="${MEMORY:-4G}"
JAVA="${JAVA:-java}"

[[ -f "$SERVER_DIR/paper.jar" ]] || die "server/paper.jar is missing. Run scripts/setup.sh first."
command -v "$JAVA" >/dev/null || die "Java $JAVA_VERSION is required (set JAVA=/path/to/java)"
have="$(java_major "$JAVA")"
(( have >= JAVA_VERSION )) || die "Minecraft $MINECRAFT_VERSION needs Java $JAVA_VERSION or newer; $JAVA is Java $have"

cd "$SERVER_DIR"
if ! grep -qs '^eula=true' eula.txt; then
  if [[ "${EULA:-}" == true ]]; then
    echo "eula=true" > eula.txt
  else
    die "Accept the Minecraft EULA (https://aka.ms/MinecraftEULA) by running: EULA=true ./start.sh"
  fi
fi

# Aikar's flags: https://docs.papermc.io/paper/aikars-flags
FLAGS=(
  -Xms"$MEMORY" -Xmx"$MEMORY"
  -XX:+AlwaysPreTouch -XX:+DisableExplicitGC -XX:+ParallelRefProcEnabled -XX:+PerfDisableSharedMem
  -XX:+UnlockExperimentalVMOptions -XX:+UseG1GC -XX:G1HeapRegionSize=8M -XX:G1HeapWastePercent=5
  -XX:G1MaxNewSizePercent=40 -XX:G1MixedGCCountTarget=4 -XX:G1MixedGCLiveThresholdPercent=90
  -XX:G1NewSizePercent=30 -XX:G1RSetUpdatingPauseTimePercent=5 -XX:G1ReservePercent=20
  -XX:InitiatingHeapOccupancyPercent=15 -XX:MaxGCPauseMillis=200 -XX:MaxTenuringThreshold=1
  -XX:SurvivorRatio=32 -Dusing.aikars.flags=https://mcflags.emc.gs -Daikars.new.flags=true
)

while true; do
  "$JAVA" "${FLAGS[@]}" -jar paper.jar --nogui "$@" && status=0 || status=$?
  [[ "${RESTART:-false}" == true ]] || exit "$status"
  echo "Server stopped (exit $status). Restarting in 5 seconds, press Ctrl+C to stop."
  sleep 5
done
