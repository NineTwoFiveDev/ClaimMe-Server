# ClaimMeRTP (not built yet)

The ClaimMeRTP repository has no source yet, so there is no config to ship. When it has one, put the
tuned `config.yml` here and `scripts/setup.sh` will copy it into `server/plugins/ClaimMeRTP/` on first setup.

What the server already provides for it:

- Paper 1.21.11 on Java 21, the same baseline as ClaimMe and ClaimMarket (`api-version: '1.21.4'`).
- ClaimMe, for skipping claimed chunks through `ClaimMeApi` (Bukkit ServicesManager).
- Vault + EssentialsX economy, if teleports should cost money.
- `world_the_end` is already disabled for claiming in ClaimMe's config; RTP will likely want the same.

`scripts/build-plugins.sh` picks the plugin up automatically once the repo has a Gradle build.
