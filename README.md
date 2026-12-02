# ClaimMe-Server

A Paper server set up for the NineTwoFive plugins: **ClaimMe** (land claiming), **ClaimMarket** (auction
house and buy orders) and **ClaimMeRTP** (random teleport, not written yet). One script downloads the pinned
Paper build and third-party plugins, builds our plugins from source, and drops in tuned configs.

## Quick start

Needs Java 21, `curl` and `git` (and access to the private plugin repos for the build step). On Windows, see
[Windows](#windows) below.

```bash
scripts/setup.sh          # downloads Paper + plugins, builds our plugins, copies configs into server/
EULA=true ./start.sh      # first start: accepts the Minecraft EULA (https://aka.ms/MinecraftEULA)
./start.sh                # later starts
```

After the first start, work through [docs/TESTING.md](docs/TESTING.md), the in-game test checklist for every plugin.

`MEMORY=6G ./start.sh` sets the heap (default 4G). `RESTART=true ./start.sh` restarts after a crash.

## Windows

The same setup runs natively on Windows 10/11 through PowerShell scripts with `.bat` launchers. It needs:

1. **Java 21 (a JDK, since the plugins are built from source).** In a terminal:
   `winget install EclipseAdoptium.Temurin.21.JDK`, then open a new terminal so `java` is on PATH.
   The scripts also find Java through `JAVA_HOME`, or take an explicit path with `-Java C:\path\to\java.exe`.
2. **Git for Windows** (`winget install Git.Git`), to clone the plugin repos. Not needed if the plugin repos are
   already checked out next to this one (`..\ClaimMe`, `..\NineTwoFiveBanking`, ...), or with `setup.bat -SkipBuild`.
   Signing in to GitHub once (Git for Windows' credential manager asks on the first clone) gives access to the
   private repos.
3. From the repo folder, in Command Prompt or PowerShell:

```bat
setup.bat                 :: downloads Paper + plugins, builds our plugins, copies configs into server\
start.bat -AcceptEula     :: first start: accepts the Minecraft EULA (https://aka.ms/MinecraftEULA)
start.bat                 :: later starts
```

`start.bat -Memory 6G` sets the heap (default 4G) and `start.bat -Restart` restarts after a crash. `setup.bat`
takes `-SkipBuild` and `-ForceConfig` like `setup.sh`. Both `.bat` files can also be double-clicked; the window
stays open at the end so you can read the output. To move to a newer Paper build, run
`powershell -ExecutionPolicy Bypass -File scripts\update-paper.ps1` (optionally with a version, e.g. `26.3`).

The `.bat` files run the `.ps1` scripts with `-ExecutionPolicy Bypass`, so Windows' default script policy doesn't
block them, and use PowerShell 7 (`pwsh`) when installed, otherwise the Windows PowerShell 5.1 that ships with
Windows. Players on the same network connect to this PC's local IP; the first start shows a Windows Firewall prompt
for Java, which has to be allowed. Git Bash and WSL can also run the `.sh` scripts unchanged.

## What's on the server

| Plugin | Version | Why |
|---|---|---|
| Paper | 1.21.11 build 132 | See *Minecraft version* below |
| ClaimMe (Premium) | built from source | Claims. `CLAIMME_EDITION=lite` in `versions.env` for Lite |
| ClaimMarket | built from source | Auction house and buy orders, with ClaimMe land perks |
| ClaimMeRTP | skipped until it has a build | `scripts/build-plugins.sh` picks it up automatically |
| NineTwoFivePermissions | built from source | Groups, permissions, prefixes and limits (`/perm`). Replaces LuckPerms |
| NineTwoFiveBanking | built from source | The economy: balances, `/pay`, `/balance`, `/baltop`, `/eco`. Required by ClaimMarket trading and ClaimMe Premium prices/upkeep |
| NineTwoFiveBasics | built from source | `/home`, `/tpa`, `/spawn`, warps, kits, chat format, moderation. Replaces EssentialsX (+ Chat, Spawn) |
| PlaceholderAPI | 2.11.7 | Soft dependency of ClaimMe and ClaimMarket |

Limits are granted through NineTwoFivePermissions, for example `/perm group vip permission set basics.homes.5`,
`claimme.chunks.<n>` or `claimmarket.listings.<n>`. Chat prefixes set there show up in NineTwoFiveBasics' chat format.
Optional: **BlueMap** or **dynmap**, which ClaimMe draws claims on.

Moving from EssentialsX and LuckPerms: `setup.sh` removes their jars (and Vault's) from `server/plugins/` but keeps
their data folders. Run `/basics import essentials` once to bring over homes, warps and the spawn. LuckPerms groups
have to be recreated with `/perm` (or `/perm import` from a YAML file); there is no automatic LuckPerms import yet.

Storage is SQLite for both plugins, which needs no setup on a single server. For a network, switch
`storage.type` to `mysql` in each plugin's config.

## Minecraft version

ClaimMe and ClaimMarket both compile against Paper 1.21.4 (`api-version: '1.21.4'`), so they run on 1.21.4 and
newer. ClaimMe's build also checks its jars against Paper 26.3. The server runs **1.21.11** because:

- It is the newest Minecraft that still runs on Java 21, which is what both plugins are built for and what
  most hosts provide. 26.x needs Java 25.
- Every plugin above supports it. Our own plugins are compiled against Paper 1.21.11.
- Worlds can only move forward. Starting on 1.21.11 keeps the option of moving to 26.x later.

To upgrade: `scripts/update-paper.sh 26.3`, set `JAVA_VERSION=25` in `versions.env`, check every jar in
`plugins.lock` has a 26.3 release, back up `server/`, then `scripts/setup.sh --skip-build`.
`scripts/update-paper.sh` with no argument moves to the newest build of the current version.

## Layout

```
versions.env            Minecraft version, pinned Paper build + SHA-256, Java version, ClaimMe edition
plugins.lock            third-party plugin jars with pinned SHA-256 and download URLs
start.sh                starts server/ with Aikar's flags; checks Java version and EULA
start.ps1, start.bat     the same for Windows (start.bat runs start.ps1)
setup.bat               Windows entry point for scripts/setup.ps1
scripts/*.ps1           Windows versions of the scripts/*.sh (lib.ps1 holds the shared helpers)
scripts/setup.sh        downloads, builds and installs configs (--skip-build, --force-config)
scripts/build-plugins.sh  builds the NineTwoFive plugins, ClaimMe, ClaimMarket, ClaimMeRTP and copies the jars to server/plugins/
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

1. `PERMISSIONS_SRC`, `BANKING_SRC`, `BASICS_SRC`, `CLAIMME_SRC`, `CLAIMMARKET_SRC`, `CLAIMMERTP_SRC`: a path
   to a checkout.
2. A sibling checkout next to this repo (`../NineTwoFivePermissions`, `../NineTwoFiveBanking`,
   `../NineTwoFiveBasics`, `../ClaimMe`, `../ClaimMarket`, `../ClaimMeRTP`).
3. A clone into `.work/src/` from GitHub.

NineTwoFiveBanking is also found under its first name, `NoneTwoFiveBanking`, for both the sibling checkout and the
clone.

A repo without a Gradle build is skipped with a warning, so the server works while ClaimMeRTP is empty.
When ClaimMeRTP gets its build, check the task and jar name at the bottom of `build-plugins.sh` and put its
tuned config in `config/plugins/ClaimMeRTP/`.
