# In-game test checklist

Manual tests for every NineTwoFive plugin on this server, to run on the first live boot and after big changes.
Tick each box as you go. If a step fails, note the console error next to it.

**You need two accounts:** an **admin** (op) and a **player** (not op, a second Minecraft account or a friend).
Many tests need both online. "Player" below always means the non-op account.

**Handy admin commands while testing:**
`/eco give <player> <amount>` to hand out test money, `/perm user <player> info` to see what someone has,
`/perm user <player> permission check <node>` to see why a permission is or isn't granted.

Contents:

1. [First boot](#1-first-boot)
2. [NineTwoFivePermissions](#2-ninetwofivepermissions)
3. [NineTwoFiveBanking](#3-ninetwofivebanking)
4. [NineTwoFiveBasics](#4-ninetwofivebasics)
5. [ClaimMe (Premium)](#5-claimme-premium)
6. [ClaimMarket](#6-claimmarket)
7. [ClaimMeRTP](#7-claimmertp)
8. [Cross-plugin checks](#8-cross-plugin-checks)
9. [Restart and persistence](#9-restart-and-persistence)

---

## 1. First boot

### Before starting

- [ ] `scripts/setup.sh` finishes with no errors.
- [ ] `server/plugins/` has these jars: NineTwoFivePermissions, NineTwoFiveBanking, NineTwoFiveBasics,
      ClaimMe-Premium, ClaimMarket, ClaimMeRTP, PlaceholderAPI.
- [ ] `server/plugins/` has **no** Vault, EssentialsX or LuckPerms jars left over.
- [ ] `server/plugins/ClaimMe/config.yml` has `economy.enabled: true`.
- [ ] `server/plugins/ClaimMarket/config.yml` has `claimme.tax-discounts.enabled: true` and
      `claimme.bonus-listings.enabled: true`.

### Console on first start (`EULA=true ./start.sh`)

- [ ] Server reaches `Done (...)! For help, type "help"` with no stack traces.
- [ ] Load order is right: NineTwoFivePermissions and NineTwoFiveBanking enable first (both `load: STARTUP`),
      then ClaimMe, then NineTwoFiveBasics, ClaimMarket and ClaimMeRTP.
- [ ] NineTwoFivePermissions logs no "falling back to attachment" warning (if it does, permissions still work,
      but note it: the permissible injection failed on this Paper build).
- [ ] ClaimMe logs its edition as Premium and finds NineTwoFiveBanking.
- [ ] ClaimMarket finds NineTwoFiveBanking and ClaimMe (no "no economy plugin" warning).
- [ ] NineTwoFiveBasics enables every module in `modules:` with no errors.
- [ ] ClaimMeRTP finds ClaimMe and NineTwoFiveBanking (`Found NineTwoFiveBanking.`), and logs no
      "players can use /rtp for free" warning.
- [ ] `/plugins` in game shows every plugin in green.
- [ ] `/papi list` shows the `ntfp`, `ntfbanking`, `claimmarket` and `claimmertp` expansions.

### Data folders created

- [ ] `plugins/NineTwoFivePermissions/permissions.db`
- [ ] `plugins/NineTwoFiveBanking/banking.db`
- [ ] `plugins/NineTwoFiveBasics/data.db`
- [ ] `plugins/ClaimMe/claims.db`
- [ ] `plugins/ClaimMarket/market.db`

### Version commands

- [ ] `/perm info`
- [ ] `/ntfbanking version`
- [ ] `/basics version`
- [ ] `/claimadmin version` says **Premium** on **Paper**.
- [ ] `/claimmarketadmin version`
- [ ] `/crtpa debug` shows the queue, the cache and ClaimMe as the claim provider.

---

## 2. NineTwoFivePermissions

### Groups and inheritance

- [ ] `/perm listgroups` shows `default` (created automatically).
- [ ] `/perm creategroup member 10` and `/perm creategroup vip 20` work. `/perm listgroups` shows both with weights.
- [ ] `/perm group member parent add default` and `/perm group vip parent add member`.
- [ ] `/perm user <player> info` shows the player in `default` with no other groups.
- [ ] `/perm user <player> parent add vip`. `/perm user <player> info` lists vip.
- [ ] `/perm group vip members` lists the player.
- [ ] A node set on `default` reaches a vip player through inheritance (check with `permission check`).

### Setting, denying and unsetting nodes

- [ ] `/perm user <player> permission set basics.fly`: the player can now `/fly`.
- [ ] `/perm user <player> permission unset basics.fly`: `/fly` is refused again, with no relog.
- [ ] `/perm group default permission set claimme.use false`: the player can no longer open `/claim`.
      Then unset it and confirm `/claim` works again.
- [ ] A player node beats a group node: group has `basics.fly`, player has `basics.fly false`, `/fly` is refused.
- [ ] Higher weight wins: give `member` `basics.heal true` and `vip` `basics.heal false`; a player in both is refused.

### Wildcards

- [ ] `/perm user <player> permission set basics.*`: the player can use staff commands such as `/heal` and `/gmc`.
- [ ] Most specific wins: add `basics.gamemode false` next to `basics.*`. `/heal` works, `/gmc` is refused.
- [ ] `/perm user <player> permission set claimmertp.*`: the player can `/rtp biome` and use `/crtpa`.
- [ ] `*` grants everything, including default-false nodes such as `claimme.bypass` and `basics.afk.exempt`.
      Remove it afterwards.
- [ ] `/perm user <player> permission check basics.heal` explains which node granted or denied it.

### Contexts

- [ ] `/perm user <player> permission set basics.fly true world=world_nether`: `/fly` works in the Nether only.
- [ ] Changing worlds recalculates straight away (no relog).
- [ ] `server=global` node applies; `server=other` node does not.

### Temporary nodes and groups

- [ ] `/perm user <player> permission settemp basics.heal true 1m`: `/heal` works, then stops after a minute
      without a relog.
- [ ] `/perm user <player> parent addtemp vip 2m`: the player is vip, then drops back after two minutes.

### Prefix, suffix and meta

- [ ] `/perm group default meta setprefix 10 "&7"` and `/perm group vip meta setprefix 20 "&6[VIP] "`.
- [ ] A vip player's chat shows the gold `[VIP] ` prefix (the higher priority wins), with the trailing space kept.
- [ ] `meta setsuffix` shows after the name in chat. `removeprefix` / `removesuffix` take it away straight away.
- [ ] `/perm group vip meta set basics.homes 5` shows under `/perm group vip info`.
- [ ] `%ntfp_prefix%`, `%ntfp_group%` and `%ntfp_limit_basics.homes%` give the right values
      (`/papi parse <player> %ntfp_group%`).

### Tracks

- [ ] `/perm createtrack ranks default member vip`.
- [ ] `/perm promote <player> ranks` moves default to member, then member to vip.
- [ ] `/perm demote <player> ranks` moves back down.

### Plugin.yml children

- [ ] With `expand-child-permissions: true`, granting `ntfbanking.player` also grants `ntfbanking.pay`
      (check with `permission check`).
- [ ] Op and plugin.yml defaults still work for nodes nobody set: a fresh non-op player has `/spawn` but not `/heal`.

### Admin commands

- [ ] `/perm export test` writes a file in `plugins/NineTwoFivePermissions/backups/`.
- [ ] `/perm import test` (or the file name) restores it.
- [ ] `/perm reload` and `/perm sync` run without errors.
- [ ] A non-op without `ntfperms.view` gets "no permission" for `/perm`.
- [ ] `/perm user <player> clear` wipes their own nodes and groups (they fall back to `default`).

---

## 3. NineTwoFiveBanking

### Player commands

- [ ] A new player starts at `starting-balance` (0 by default). `/bal` shows `$0.00`.
- [ ] `/eco give <player> 1000`: `/bal` shows `$1,000.00`.
- [ ] `/bal <admin>` from the player shows the admin's balance (`ntfbanking.balance.others` is on by default).
- [ ] `/money` and `/bal` aliases work.
- [ ] `/pay <admin> 100` moves exactly 100. Both balances change.
- [ ] `/pay` more than you have: refused, balance unchanged.
- [ ] `/pay <admin> 0`, `/pay <admin> -5` and `/pay <admin> 0.001`: refused (minimum 0.01).
- [ ] `/pay <admin> 10.999` rounds **down** to 10.99.
- [ ] `/pay` to yourself is refused.
- [ ] `/pay` to an offline player who has joined before works, and they see the new balance when they log in.
- [ ] `/pay` to a name that never joined gives a clear error.
- [ ] `/baltop` lists the richest players. `/baltop 2` pages.

### Admin commands

- [ ] `/eco take <player> 50`, `/eco set <player> 500`, `/eco reset <player>` each do what they say.
- [ ] `/eco give` past `max-balance` (1,000,000,000,000) is refused.
- [ ] `/ntfbanking save` writes balances straight away. `/ntfbanking reload` picks up a changed `currency.symbol`.
- [ ] The player cannot run `/eco` (op only by default).

### Placeholders

- [ ] `%ntfbanking_balance%`, `%ntfbanking_balance_formatted%`, `%ntfbanking_top_1_name%`,
      `%ntfbanking_top_1_balance%`.

---

## 4. NineTwoFiveBasics

### Spawn

- [ ] `/setspawn` (admin), then `/spawn` from somewhere else: 3-second warmup, then teleport.
- [ ] Moving during the warmup cancels it. Taking damage during the warmup cancels it.
- [ ] Admin (`basics.teleport.bypass-warmup`) teleports instantly.
- [ ] `/spawn <player>` (admin) sends the player.
- [ ] A brand-new account spawns at spawn (`on-first-join`).
- [ ] Dying without a bed respawns at spawn (`on-respawn`). With a bed, the bed wins (`override-beds: false`).

### Homes

- [ ] `/sethome`, `/sethome base`, `/home`, `/home base`, `/delhome base` work.
- [ ] `/homes` opens a menu. Clicking a home teleports there.
- [ ] With no Permissions limit set, the player stops at 2 homes (config `homes.limits.default`).
- [ ] `/home <player>:<name>` works for the admin (`basics.home.others`), not for the player.
- [ ] Limits from NineTwoFivePermissions: see [Basics limits from Permissions](#basics-limits-and-prefixes-from-permissions).

### Warps

- [ ] `/setwarp shop` (admin). `/warp shop` from the player. `/warps` opens a menu with an emerald for `shop`.
- [ ] `/warp shop <player>` (admin) sends someone. `/delwarp shop` removes it.
- [ ] Set `warps.per-warp-permissions: true` and `/basics reload`: the player is refused until given
      `basics.warps.shop`.

### TPA

- [ ] `/tpa <admin>`: admin gets a clickable request. `/tpaccept` teleports the player after the warmup.
- [ ] `/tpahere <admin>` then `/tpaccept`: the admin goes to the player.
- [ ] `/tpdeny` refuses. `/tpacancel` withdraws.
- [ ] `/tparequests` opens a menu: left-click accepts, right-click denies.
- [ ] A request expires after `tpa.timeout-seconds` (120).

### Back

- [ ] After any teleport, `/back` returns to where you were.
- [ ] After dying, the admin's `/back` returns to the death point (`basics.back.ondeath`). The player's does not.

### Messaging

- [ ] `/msg <admin> hi`, then `/r hello` replies.
- [ ] `/ignore <admin>` from the player: the admin's messages and chat no longer reach them. `/ignore` lists who.
      Admin is exempt (`basics.ignore.exempt`) and still gets through.
- [ ] `/socialspy` on the admin shows other players' private messages.

### Chat

- [ ] Chat uses the format `<prefix><name><suffix> » <message>`.
- [ ] Hovering a name shows playtime, first join and world. Clicking it starts a `/msg`.
- [ ] Players without `basics.chat.format` can't use colour tags in their messages.

### Admin tools

- [ ] `/fly`, `/fly <player>`.
- [ ] `/gmc`, `/gms`, `/gma`, `/gmsp`, `/gamemode creative <player>`.
- [ ] `/heal`, `/feed`, `/god` (with `<player>` versions).
- [ ] `/speed 5` for walking and for flying, `/speed 1` to reset.
- [ ] `/tp <player>`, `/tp <player> <player>`, `/tphere <player>`.
- [ ] `/invsee <player>` shows their inventory; editing works only with `basics.invsee.modify`.
- [ ] `/enderchest`, `/enderchest <player>`.
- [ ] `/hat` (player too), `/workbench`.
- [ ] `/seen <player>`, `/list`, `/broadcast <message>`, `/motd`, `/rules`.
- [ ] MOTD shows on join (`motd-on-join`).
- [ ] The player only sees and tab-completes commands they have permission for.

### Moderation

- [ ] `/mute <player> 1m`: their chat is blocked; it lifts after a minute. `/unmute` lifts it early.
- [ ] `/tempmute` works the same.
- [ ] `/kick <player> reason`.
- [ ] `/tempban <player> 2m test`: they can't rejoin until it ends. `/unban` lifts it.
- [ ] `/ban <player> test` puts them in the vanilla ban list (`banned-players.json`), and `/pardon` also lifts it.
- [ ] Staff with `basics.moderation.notify` see each action.
- [ ] Exempt nodes protect staff: banning, kicking or muting an op is refused.
- [ ] `/vanish`: the player can't see the admin in game or in tab. Staff with `basics.vanish.see` still can.

### Kits

- [ ] `/kit` opens a menu. The player can claim `starter` (`basics.kits.starter`).
- [ ] `/createkit test 1m` saves the admin's inventory as a kit. `/kit test` gives it; a second try within a
      minute is refused (admin bypasses with `basics.kit.bypass-cooldown`, so test cooldown on the player
      after giving them `basics.kits.test`).
- [ ] `/kit test <player>` (admin) and `/delkit test`.

### AFK

- [ ] `/afk` toggles AFK, with a broadcast and `[AFK]` in the tab list.
- [ ] Standing still for 5 minutes (`idle-seconds: 300`, lower it for the test) marks you AFK automatically.
- [ ] Sitting in a water stream or AFK pool does **not** count as activity.
- [ ] Moving, chatting or running a command clears AFK.
- [ ] With `kick-after-seconds` set, the player is kicked after that long; the admin is not (`basics.afk.kick-exempt`).
- [ ] A player with `basics.afk.exempt` is never marked AFK automatically.

### Playtime

- [ ] `/playtime` shows total and active time. `/playtime <player>` works for the admin only.
- [ ] `/playtimetop` lists the top players.
- [ ] Rewards: see [Playtime rewards](#playtime-rewards-through-banking).

### ClaimMe integration

See [Claim-aware teleports](#claim-aware-teleports-basics-and-claimme).

### Staff tools

- [ ] `/warn <player> reason`: they get the warning notice.
- [ ] `/note <player> text`, `/notes <player>`, `/delnote <id>`.
- [ ] `/history <player>` lists warns, mutes, kicks and bans with dates and who did them.
- [ ] `/punish <player>` opens a menu with spam, toxicity, griefing and cheating. Clicking one applies the action
      and duration from `staff.presets`.

### Discord

- [ ] Paste a test channel's webhook into `discord.webhook-url` and `/basics reload`.
- [ ] A warn, kick, mute, tempmute, ban, tempban, unban and unmute each post to the channel.
- [ ] With the URL empty, nothing is posted and nothing errors.

### Core

- [ ] `/basics reload` applies config changes.
- [ ] `/basics perf` opens a live menu refreshing every second, with TPS, MSPT and a line per module.
- [ ] `/basics perf` from the console prints a table. `/basics perf reset` zeroes it.
- [ ] Turning a module off in `modules:` and restarting removes its commands entirely.

### EssentialsX import (only if you have old Essentials data)

- [ ] With `plugins/Essentials/` present and nobody online, run `/basics import essentials`.
- [ ] Homes, warps, spawn and kits come over. Mutes, ignores and first/last seen come over.
- [ ] Old bans still apply (they are vanilla bans already).

---

## 5. ClaimMe (Premium)

### Claim items

- [ ] A brand-new player receives a Claim Anchor (lodestone) on first join.
- [ ] Placing the anchor claims that chunk and says "Claim Anchor placed". Right-clicking it opens the claim menu.
- [ ] A second anchor in the same chunk is refused.
- [ ] Holding a golden shovel shows the claim borders. Right-clicking with it opens the claim menu.

### Claim menu and chunk map

- [ ] `/claim` (and `/claims`, `/land`) opens the 9x5 chunk map.
- [ ] The map rotates with the way you face (`follow-player-facing`).
- [ ] Clicking an unclaimed chunk next to your claim claims it. Clicking your own chunk unclaims it.
- [ ] The menu shows "Chunks: used/max" and "Claims: used/max".
- [ ] Claiming a chunk that doesn't touch your claim is refused (`require-adjacent-chunks`).
- [ ] Unclaiming a chunk that would split the claim in two is refused.
- [ ] Claiming is refused in `world_the_end`.

### Limits

- [ ] A new player can claim 4 chunks (`starting-chunks`), then gets "limit reached".
- [ ] Separate claims stop at 5 (`max-claims-per-player`).
- [ ] Permission overrides: see [ClaimMe and ClaimMarket limits](#claimme-and-claimmarket-limits-from-permissions).

### Borders

- [ ] `/claim borders` toggles glowing walls on and off.
- [ ] Colours: green for your own claim, light blue for one you're trusted in, red for others'.
- [ ] Borders show for 10 seconds after claiming or unclaiming.
- [ ] The walls are only visible to you (the other account doesn't see them) and have no hitbox.

### Protection (player in the admin's claim)

- [ ] Can't break or place blocks, use buckets or edit signs.
- [ ] Can't open chests, barrels or furnaces (`visitor-containers: false`).
- [ ] Can't use doors, buttons or levers (`visitor-interact: false`).
- [ ] Can't hurt animals (`visitor-pet-damage: false`). Can trade with villagers (`villager-trading: true`).
- [ ] Can't PvP inside the claim (`pvp: false`).
- [ ] Arrows, thrown potions and TNT lit by the player are blocked too.
- [ ] Water and lava poured outside don't flow in. Pistons outside can't push blocks in.
- [ ] Creeper explosions and fire spread don't damage the claim.
- [ ] Denial messages appear in the action bar and aren't spammed.
- [ ] Entering and leaving a claim shows "Entering <owner>'s claim" / "Leaving ..." in the action bar.
- [ ] The admin with `claimme.bypass` can build anywhere. A normal op without it cannot.

### Flags and trust

- [ ] Claim settings menu lists every flag with its description. Toggling one says "Flag X is now on/off" and
      takes effect at once (for example turn on visitor containers, and the player can open the chest).
- [ ] Trust the player through the trust menu: they can now build and open chests.
- [ ] Set them back to visitor: they're blocked again.
- [ ] You can't change your own role.
- [ ] Deleting a claim from the settings menu asks for confirmation and removes it.

### Economy (Premium, with NineTwoFiveBanking)

See [ClaimMe payments](#claimme-payments-through-banking).

### Expiry

- [ ] `expiration.inactive-days: 60`. Not practical to test live; just confirm no errors in the console when the
      hourly check runs.

### Admin

- [ ] `/claimadmin reload` reloads config and messages and reports the time taken.
- [ ] `/claimadmin import griefprevention` (only if you have GriefPrevention data) imports claims and prints a summary.
- [ ] The player can't use `/claimadmin`.

---

## 6. ClaimMarket

### Opening the market

- [ ] `/market` opens the hub. `/ah` (and `/auction`) opens the auction house. `/orders` opens buy orders.

### Auction house

- [ ] Hold an item and `/ah sell 100`: listed for the default duration (12h). The listing appears in `/ah`.
- [ ] `/ah sell 100 1d` uses the chosen duration.
- [ ] `/ah sell` with no price opens the create-listing menu.
- [ ] Prices below 1 or above 1,000,000,000 are refused.
- [ ] Blacklisted items (bedrock, spawner, command block...) are refused.
- [ ] Listing again within 3 seconds is refused (`listing-cooldown`); the admin bypasses it.
- [ ] Category tabs sort items correctly (a pickaxe in tools, a sword in combat, food in food).
- [ ] `/ah search diamond` finds diamond listings. Sorting works.
- [ ] `/ah listings` shows your own listings. Cancelling one returns the item to the bin.
- [ ] The player stops at 10 listings (`max-listings`).
- [ ] Payments: see [ClaimMarket payments](#claimmarket-payments-through-banking).

### Collection bin

- [ ] `/ah bin` shows expired listings and items delivered by buy orders. Clicking collects into your inventory.
- [ ] With a full inventory, collecting leaves the rest in the bin.
- [ ] Let a short listing (temporarily add `1m` to `durations`) expire: it moves to the bin and the seller is told.

### Buy orders

- [ ] `/orders create diamond 10 50`: an order for 10 diamonds at 50 each. 500 is taken from your balance at once
      (escrow).
- [ ] `/orders create hand 16 5` uses the held item.
- [ ] `/orders mine` lists your orders.
- [ ] The other account fills part of the order (for example 4 diamonds) from `/orders`: they're paid, minus 2%
      fulfillment tax; the buyer receives the diamonds in their bin.
- [ ] A renamed or enchanted diamond can't fill the order (`plain-items-only`).
- [ ] Cancelling an order refunds the unspent escrow.
- [ ] Orders above 4,096 items or over 5 open orders are refused.

### Notifications and admin

- [ ] Selling while the seller is offline: on join they're told about the sale after 3 seconds.
- [ ] `/claimmarketadmin reload`, `/claimmarketadmin payouts`.
- [ ] Pressing Q on someone's listing as admin removes it and sends the item back to its owner.
- [ ] The player can't remove other people's listings.

### Placeholders

- [ ] `%claimmarket_listings%`, `%claimmarket_listings_max%`, `%claimmarket_orders%`, `%claimmarket_orders_max%`,
      `%claimmarket_bin%` (counts may lag up to 30 seconds).

---

## 7. ClaimMeRTP

### Basic /rtp

- [ ] `/rtp` (also `/wild`): 5-second warmup with a boss bar and action bar, then teleport between 500 and 5,000
      blocks from spawn.
- [ ] You land on solid ground, not in water, lava, leaves, powder snow or a cave with no headroom.
- [ ] Fall damage is reset and you're invulnerable for 3 seconds on arrival. Hitting something ends it early.
- [ ] Sound and title play on arrival.
- [ ] Moving more than half a block or taking damage during the warmup cancels it.
- [ ] `/rtp cancel` cancels.
- [ ] A second `/rtp` straight away is refused: 300-second cooldown. The admin bypasses it.
- [ ] Running `/rtp` 10 times in a row (admin) never stalls the server; check `/basics perf` or MSPT.

### Worlds and biomes

- [ ] `/rtp` in the Nether (disabled there) sends you to the overworld (`fallback-world: world`).
- [ ] `/rtp world_nether` is refused while the Nether is disabled. Enable it in config, `/crtpa reload`, and the
      admin lands below y=120.
- [ ] The player can't `/rtp <world>` without `claimmertp.world.<name>` (or `claimmertp.world.*`).
- [ ] `/rtp desert` (admin) lands in a desert. `/rtp biome` opens the biome selector; clicking an icon works.
- [ ] The player can't use biomes without `claimmertp.biome`.

### Signs and zones

- [ ] Admin writes `[rtp]` on line 1 of a sign: it's restyled and waxed. Right-clicking it RTPs you.
- [ ] Line 2 set to a world and line 3 to a biome are honoured.
- [ ] The player can't break the sign or the block behind it. Explosions and pistons can't either.
- [ ] `/crtpa zone pos1`, `pos2`, `create <name>`: walking into the box starts an RTP (no warmup by default).
- [ ] `/crtpa zone list` and `/crtpa zone remove <name>`.

### Admin

- [ ] `/crtpa send <player>` teleports them at once, with no warmup, cooldown or cost.
- [ ] `/crtpa reload` and `/crtpa debug`.

### Cooldown groups

- [ ] Give the player `claimmertp.cooldown.vip`: their cooldown is 120 seconds instead of 300.
      With both `vip` and `mvp`, the lower one (30) wins.

### RTP economy (through NineTwoFiveBanking)

ClaimMeRTP charges through NineTwoFiveBanking. For these checks set `economy.enabled: true` and `cost: 100` in
`plugins/ClaimMeRTP/config.yml`, then `/crtpa reload`.

- [ ] `/crtpa debug` shows the economy as NineTwoFiveBanking.
- [ ] Player with $0: `/rtp` is refused with "You need $100.00 to RTP. You have $0.00."
- [ ] `/eco give <player> 250`, then `/rtp`: "Charged $100.00 for this teleport.", `/bal` shows $150.00, and they teleport.
- [ ] Cancel the warmup by moving: "Refunded $100.00." (`refund-on-failure: true`).
- [ ] With `charge-upfront: false`: no charge at the start; the money is taken just before the teleport.
- [ ] The admin (op, `claimmertp.bypass.cost`) is never charged.
- [ ] `/crtpa send <player>` never charges.
- [ ] RTP signs and zones charge the same way.
- [ ] Without NineTwoFiveBanking (test server only: remove its jar and restart), with `economy.enabled: true`:
      the console warns "players can use /rtp for free" at startup, `/rtp` works for free for the player, and
      the first paid `/rtp` logs one "RTP is free until it is" warning (not one per teleport).

---

## 8. Cross-plugin checks

These are the ones most likely to break, because they only work when two plugins talk to each other.

### Permissions hook: every plugin sees NineTwoFivePermissions

- [ ] Deny one default-true node per plugin on the `default` group and confirm each plugin refuses it, with
      no relog:
  - [ ] `claimme.use false`: `/claim` refused.
  - [ ] `claimmarket.use false`: `/ah` refused.
  - [ ] `ntfbanking.pay false`: `/pay` refused.
  - [ ] `basics.home false`: `/home` refused.
  - [ ] `claimmertp.use false`: `/rtp` refused.
- [ ] Unset each one again and confirm it works.
- [ ] Grant one op-only node per plugin to the player and confirm it now works:
      `claimme.admin.reload`, `claimmarket.admin.reload`, `ntfbanking.admin.eco`, `basics.heal`,
      `claimmertp.admin.debug`.
- [ ] Wildcards across plugins: `claimmarket.*` lets the player use `/claimmarketadmin`; `ntfbanking.*` lets them
      use `/eco`; `claimmertp.world.*` lets them `/rtp world_nether` (with the Nether enabled).
- [ ] Brigadier commands (Basics) update when permissions change: after granting `basics.heal`, `/heal`
      tab-completes for the player without a relog. If it only appears after a relog, note it.

### ClaimMe and ClaimMarket limits from Permissions

Both read NineTwoFivePermissions meta as well as numbered nodes. ClaimMe follows the shared rule (meta `<key>`, then
`<key>.unlimited`, then the highest `<key>.<n>`). In ClaimMarket, meta replaces the config limit exactly, while
nodes only ever raise it.

- [ ] `/perm group vip meta set claimme.chunks 200`, player in vip: the claim menu shows max 200 chunks, whatever
      their play time.
- [ ] `/perm user <player> meta set claimme.claims 8`: max claims becomes 8.
- [ ] Meta beats the node: with meta `claimme.chunks 30` and node `claimme.chunks.50`, the limit is 30.
- [ ] Meta `claimme.chunks 0` means unlimited (∞). So does node `claimme.chunks.unlimited`.
- [ ] `meta unset claimme.chunks`: the menu goes back to the play-time allowance (no relog).
- [ ] `/perm user <player> permission set claimme.chunks.20`: the claim menu shows max 20 chunks.
- [ ] `/perm user <player> permission set claimme.claims.8`: max claims becomes 8.
- [ ] With both `claimme.chunks.10` and `claimme.chunks.20` (one from a group), the highest (20) wins.
- [ ] `claimme.chunks.0` means unlimited (∞).
- [ ] `/perm user <player> permission set claimmarket.listings.25`: `%claimmarket_listings_max%` shows 25 and they
      can list more than 10.
- [ ] `claimmarket.orders.unlimited` removes the order cap.
- [ ] `/perm group vip meta set claimmarket.listings 25`, player in vip: `%claimmarket_listings_max%` shows 25 and
      the 26th listing is refused. Meta below the config value lowers it: meta `claimmarket.listings 3` stops them
      at 3.
- [ ] `/perm user <player> meta set claimmarket.orders 1`: the second buy order is refused.
- [ ] Offline player: `/papi parse <offline player> %claimmarket_listings_max%` shows their meta value (the very
      first call may show the config value while their data loads; run it again).
- [ ] A node granted through a group (not directly on the player) also works.
- [ ] A node with `world=world` context counts only in that world.

### Basics limits and prefixes from Permissions

- [ ] With nothing set, the player gets 2 homes (Basics config fallback).
- [ ] `/perm group vip meta set basics.homes 5`, player in vip: they can set 5 homes.
- [ ] Instead, `/perm user <player> permission set basics.homes.7`: they can set 7.
- [ ] Meta beats the node: with meta `basics.homes 5` and node `basics.homes.7`, the limit is 5.
- [ ] `basics.homes.unlimited` removes the cap.
- [ ] `/perm user <player> meta set basics.claimwarp 1`: only one claim warp allowed (config default is 3).
- [ ] Prefix and suffix from `/perm ... meta setprefix` show in chat straight away, both `&6` codes and
      MiniMessage tags like `<gold>`.
- [ ] Changing a prefix updates the next chat message without a relog.
- [ ] Removing NineTwoFivePermissions (test server only) falls back to `homes.limits` in Basics config with no errors.

### ClaimMe payments through Banking

Config on this server: `cost-per-chunk: 100`, `refund-ratio: 0.5`.

- [ ] Player with $0 tries to claim a chunk: refused with "costs $100.00, which you cannot afford". No chunk claimed.
- [ ] `/eco give <player> 250`, claim a chunk: "Paid $100.00", `/bal` shows $150.00.
- [ ] Unclaim it: "Refunded $50.00", `/bal` shows $200.00.
- [ ] Placing a Claim Anchor charges the same price (and is refused without the money).
- [ ] Upkeep (optional): set `upkeep.enabled: true`, `interval-hours` very low, `/claimadmin reload`. Upkeep is
      charged per chunk and "Paid X upkeep" appears. With $0, "could not be paid" appears and the claim is released
      after `grace-days`.
- [ ] `/baltop` reflects the payments.

### ClaimMarket payments through Banking

Config: 5% sales tax, 2% buy order fulfillment tax, no listing fee.

- [ ] Player with $0 tries to buy a $100 listing: refused, no item given.
- [ ] Player with $200 buys the admin's $100 listing: player is charged $100, gets the item; admin receives $95
      (5% tax). Check both `/bal`s.
- [ ] Seller offline at the moment of sale: the $95 is paid (`/claimmarketadmin payouts` if it's queued) and they're
      told on join.
- [ ] Buy order of 10 x $50: buyer's balance drops by $500 at creation. Seller fills 10: seller gets $490 (2% tax).
- [ ] Cancelling a half-filled order refunds exactly the unfilled part.
- [ ] Two accounts clicking the same listing at the same time: only one gets it, the other is not charged.
- [ ] Stopping NineTwoFiveBanking (test server only): `/ah` shows "The market is unavailable" instead of erroring.

### ClaimMe land perks in ClaimMarket

- [ ] Seller with 1+ claimed chunks lists an item: sales tax drops from 5% to 4% (tier `1: 1`). The menu shows it.
- [ ] Give the seller 16 chunks (`claimme.chunks.16`, then claim them): tax drops to 3% and they get 2 extra
      listing slots (12 total, or 2 above their permission limit).
- [ ] Set `claimme.require-claim-to-open: true`: the player can only open `/ah` while standing in their own or a
      trusted claim. Admin bypasses with `claimmarket.bypass.claim`.

### Claim-aware teleports (Basics and ClaimMe)

- [ ] Player stands in the admin's claim (untrusted) and runs `/sethome`: refused with "You aren't trusted in the
      claim".
- [ ] Admin trusts the player: `/sethome` there now works.
- [ ] Player has a home in a claim, then the admin un-trusts them: `/home` there is refused.
- [ ] Admin stands in their own claim and the untrusted player sends `/tpa <admin>`: on accept, the teleport is
      refused ("isn't trusted in the claim you're standing in").
- [ ] Same with the player trusted: it works.
- [ ] Staff with `basics.claims.bypass` can `/sethome` and `/tpa` into any claim.
- [ ] `/warp` and `/spawn` are not blocked by claims (admin warps should always work).
- [ ] `/rtp` never lands within 2 chunks of a claim (`claimme.buffer-chunks: 2`). Try near a cluster of claims.

### Claim warps

- [ ] Standing in your own claim, `/setclaimwarp farm public`: "Public claim warp farm set".
- [ ] Outside any claim you own, `/setclaimwarp` is refused.
- [ ] `/claimwarp` lists warps (menu with GUI on). `/claimwarp farm` from the other account teleports them.
- [ ] `/setclaimwarp secret private`: untrusted players are refused; trusted players can use it.
- [ ] The 4th claim warp is refused (`max-per-player: 3`). `basics.claimwarp.unlimited` removes the cap.
- [ ] Deleting the claim makes the warp say "The claim for farm no longer exists".
- [ ] `/delclaimwarp farm`.

### Playtime rewards through Banking

- [ ] Temporarily set `playtime.rewards.first-hour.after: 1m` and `hourly.every: 1m`, `/basics reload`.
- [ ] After a minute of active play the player gets $250 and the message; `/bal` agrees.
- [ ] Every minute after, +$50.
- [ ] Time spent AFK does not count towards rewards.
- [ ] `first-hour` pays only once, even after relogging.
- [ ] Put the config back to `1h` afterwards.

### PlaceholderAPI in Basics chat

- [ ] Change `chat.format` to include `<papi:ntfbanking_balance_formatted>`, `/basics reload`: each chat line shows
      the sender's balance.
- [ ] `<papi:ntfp_group>` shows their primary group.

---

## 9. Restart and persistence

Do some of everything above, then `stop` the server and start it again.

- [ ] Groups, nodes, prefixes, tracks and temporary nodes survive (temp ones still expire on time).
- [ ] Balances survive, including a payment made just before `stop`.
- [ ] Homes, warps, spawn, kits, kit cooldowns, mutes, notes and history survive.
- [ ] Playtime keeps counting from where it was.
- [ ] Claims, trust and flags survive. Borders and protection work right after the restart.
- [ ] Listings, buy orders, escrow and bin items survive. A listing that expired while the server was off moves to
      the bin.
- [ ] RTP cooldowns survive (`cooldown.persist: true`). RTP signs and zones survive.
- [ ] A hard kill (close the window, not `stop`) loses at most the last 30 seconds of balances and claims, and
      nothing in Permissions or Basics (those save each change as it happens).
- [ ] No errors in the console on the second start.
