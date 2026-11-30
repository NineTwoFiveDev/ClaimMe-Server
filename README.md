# ClaimMe-Server

A Paper server set up for the NineTwoFive plugins: **ClaimMe** (land claiming), **ClaimMarket** (auction
house and buy orders) and **ClaimMeRTP** (random teleport, not written yet). One script downloads the pinned
Paper build and third-party plugins, builds our plugins from source, and drops in tuned configs.

## Quick start

Needs Java 21, `curl` and `git` (and access to the private plugin repos for the build step).

```bash
scripts/setup.sh          # downloads Paper + plugins, builds our plugins, copies configs into server/
EULA=true ./start.sh      # first start: accepts the Minecraft EULA (https://aka.ms/MinecraftEULA)
./start.sh                # later starts
```

`MEMORY=6G ./start.sh` sets the heap (default 4G). `RESTART=true ./start.sh` restarts after a crash.

## What's on the server

| Plugin | Version | Why |
|---|---|---|
| Paper | 1.21.11 build 132 | See *Minecraft version* below |
| ClaimMe (Premium) | built from source | Claims. `CLAIMME_EDITION=lite` in `versions.env` for Lite |
| ClaimMarket | built from source | Auction house and buy orders, with ClaimMe land perks |
| ClaimMeRTP | skipped until it has a build | `scripts/build-plugins.sh` picks it up automatically |
| NineTwoFiveBanking | built from source | The economy: balances, `/pay`, `/balance`, `/baltop`, `/eco`. Required by ClaimMarket trading and ClaimMe Premium prices/upkeep |
| EssentialsX (+ Chat, Spawn) | 2.22.0 | Basic commands. Its economy commands step aside for NineTwoFiveBanking's |
| PlaceholderAPI | 2.11.7 | Soft dependency of ClaimMe and ClaimMarket |

Recommended but added by hand (no stable direct download URL): **LuckPerms**, so you can grant
`claimme.chunks.<n>` and `claimmarket.listings.<n>`. Optional: **BlueMap** or **dynmap**, which ClaimMe draws
claims on.

Storage is SQLite for both plugins, which needs no setup on a single server. For a network, switch
`storage.type` to `mysql` in each plugin's config.

## Minecraft version

ClaimMe and ClaimMarket both compile against Paper 1.21.4 (`api-version: '1.21.4'`), so they run on 1.21.4 and
newer. ClaimMe's build also checks its jars against Paper 26.3. The server runs **1.21.11** because:

- It is the newest Minecraft that still runs on Java 21, which is what both plugins are built for and what
  most hosts provide. 26.x needs Java 25.
- Every third-party plugin above has an official release for it. EssentialsX 2.22.0 supports 1.21.11 and
  26.1.2; 26.3 support is only on its development branch so far.
- Worlds can only move forward. Starting on 1.21.11 keeps the option of moving to 26.x later.

To upgrade: `scripts/update-paper.sh 26.3`, set `JAVA_VERSION=25` in `versions.env`, check every jar in
`plugins.lock` has a 26.3 release, back up `server/`, then `scripts/setup.sh --skip-build`.
`scripts/update-paper.sh` with no argument moves to the newest build of the current version.

## Layout

```
versions.env            Minecraft version, pinned Paper build + SHA-256, Java version, ClaimMe edition
plugins.lock            third-party plugin jars with pinned SHA-256 and download URLs
start.sh                starts server/ with Aikar's flags; checks Java version and EULA
scripts/setup.sh        downloads, builds and installs configs (--skip-build, --force-config)
scripts/build-plugins.sh  builds NineTwoFiveBanking, ClaimMe, ClaimMarket, ClaimMeRTP and copies the jars to server/plugins/
scripts/update-paper.sh moves versions.env to the newest Paper build
config/                 config templates, copied into server/ only where the file doesn't exist yet
server/                 the running server (git-ignored)
```

### Config templates

`config/` mirrors `server/`. `setup.sh` copies each file only if it is missing, so in-game changes and the
plugins' own config updates are never overwritten. `--force-config` resets them to the templates.

Changes from the plugin defaults:

- `plugins/ClaimMe/config.yml`: `economy.enabled: true` (NineTwoFiveBanking is installed).
- `plugins/ClaimMarket/config.yml`: ClaimMe land perks on (`claimme.tax-discounts` and
  `claimme.bonus-listings`).
- `server.properties`: survival, normal difficulty, 50 players, view distance 10, simulation distance 8.

### Where plugin sources come from

`scripts/build-plugins.sh` uses, per plugin, the first of:

1. `BANKING_SRC`, `CLAIMME_SRC`, `CLAIMMARKET_SRC`, `CLAIMMERTP_SRC`: a path to a checkout.
2. A sibling checkout next to this repo (`../NineTwoFiveBanking`, `../ClaimMe`, `../ClaimMarket`, `../ClaimMeRTP`).
3. A clone into `.work/src/` from GitHub.

A repo without a Gradle build is skipped with a warning, so the server works while ClaimMeRTP is empty.
When ClaimMeRTP gets its build, check the task and jar name at the bottom of `build-plugins.sh` and put its
tuned config in `config/plugins/ClaimMeRTP/`.
