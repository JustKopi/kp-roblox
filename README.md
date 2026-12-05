# Steal the XMAS

Roblox place: `Steal the XMAS.rbxl` (models, meshes, lighting) + scripts in `src/` synced with [Rojo](https://rojo.space).

## Layout

| Folder | Roblox location |
|---|---|
| `src/ReplicatedStorage/STXv2` | ReplicatedStorage.STXv2 (shared config + modules) |
| `src/ServerScriptService/STXv2` | ServerScriptService.STXv2 (server; entry `Main.server.luau`) |
| `src/StarterPlayer/StarterPlayerScripts/STXv2Client` | client; entry `Main.client.luau` |
| `legacy/V1Backup` | old v1 scripts (ServerStorage.V1Backup) – reference only, **not synced** |
| `docs-hierarchy.txt` | full instance tree of the place file |

File naming: `*.server.luau` = Script, `*.client.luau` = LocalScript, `*.luau` = ModuleScript.

`GameConfig` is a folder module: `GameConfig/init.luau` holds the small sections and the helper
functions, while the big sections are child modules (`Map`, `Eggs`, `Guardians`, `Launchers`, `Boss`,
`MiniBosses`, `Levels`, `UI`, `Models`). `GameConfig/Pets/` has one file per pet (`P01.luau` …),
listed in order in `Pets/init.luau`. Code still uses `require(GameConfig)` and gets the same table.
To add a pet: add `Pets/<Id>.luau` and a `require(script["<Id>"])` line in `Pets/init.luau`.

## Working with Rojo

1. Open `Steal the XMAS.rbxl` in Roblox Studio and install the Rojo Studio plugin.
2. In this folder run `rojo serve`, then press **Connect** in the plugin.
3. Edit the `.luau` files; Studio updates live. Save the place from Studio as usual.

The project only owns the three `STXv2*` folders (`$ignoreUnknownInstances`), so the models in
`ReplicatedStorage.Models`, lighting, etc. stay untouched in the place file.

The world (map, plots, treadmills, track, hub decor, market village) is built **at runtime** by
`World.luau`, `Style.luau`, `HubDecor.luau`, `TrackBuilder.luau`, `RunLoop.luau` and `Village.luau`.

## Modules added in this repo

| Module | What it does |
|---|---|
| `RunLoop.luau` | **Jingle Loop**: an oval running track west of the hub. You enter it through an opening in the west wall. Running laps trains at 60% of your treadmill rate. Each extra runner adds +10% (up to +50%). Every lap pays Cash and XP. The area is a no-PvP zone. |
| `Village.luau` | **Jinglewild Christmas Market** at the start of the track, at the entrance to Tinsel Meadow (Z 215–400). It has stalls, light strings, a big tree, a skating rink, a carousel and braziers. The *Hot Cocoa* stall gives a speed boost; the *Ornaments* stall opens Holiday Styles. |
| `Heist.luau` | **Great Tree Heist** at the end of the track (see below). |
| `PetLooks.luau` | Maps the 30 pet ids onto the 10 AI pet models (P31–P40): 2 species per biome, each in 3 tiers. The ids are unchanged, so existing saves keep working. |
| `Life.luau` | Server NPCs: vendors, shoppers, carolers, hub strollers and joggers on the loop. They use their own collision group, so they never block players. |
| `Ambient.luau` (client) | Field of view and wind streaks scale with real running speed. Bird flocks fly over the map. |

## Great Tree Heist

1. **Steal:** the Great Tree stands at the end of the track (Z ≈ 5120). Hold the prompt for 2.5 s to steal it.
2. **Carry:** the thief carries the tree on their back and walks 10% slower. Every nest guardian on the map hunts them, and hunters keep spawning ahead of them. If anything catches the thief, the tree goes back to the grove.
3. **Deliver:** the tree must go to the **Escape Arena**, not home. The arena is east of the plaza, through an opening in the hub's east wall. The thief has 5 minutes to get there.
4. **Survive:** when the thief enters the arena, the gate seals and everyone runs at a fixed 30 studs/s, so Speed stats do not matter. Creatures pour out of six caves for 45 s and get faster over time.
5. **Reward:** surviving gives a large Cash reward that grows with rebirths and level, 450 XP, the rarest ornament from the last biome, and the *Tree Thief* title. The tree regrows 60 s after a success and 25 s after a failure.

The `ClientAnim.luau` workaround: the place uses `Workspace.AuthorityMode = Server`, which overwrites local edits to server-owned parts. ClientAnim therefore animates local copies of creatures, pets, eggs and spinners, and hides the originals locally with `LocalTransparencyModifier`.

## Admin panel

Admins see an **ADMIN (P)** button at the top centre of the screen; pressing **P** also opens the panel. The panel has six tabs:

- **Player**: Cash, Speed, Level/XP, Rebirths and Boost; a walk-speed override; god mode; ignore gates; fly and noclip (local only); heal and respawn; max upgrades; unlock all styles; save the profile; reset the profile.
- **Items**: give any ornament (egg), hatch everything now, collect income, and test-grant any Robux product for this session.
- **World**: start Krampus in 60 s or 10 s, start any event, toggle Double Cash or Train Party, set the time of day, and send an announcement to everyone.
- **Teleport**: your lodge, the plaza, the treadmills, the Jingle Loop, the Krampus Arena, every biome, the Christmas Market village and the mini-bosses.
- **Players**: choose which player the Player and Items tabs act on; go to, bring or kick that player.
- **Feedback**: messages players sent with the 💬 button on the HUD (newest first, last 200 kept). Refresh reloads the list; Delete removes one.

Who counts as an admin:

- In Studio, everyone.
- In live servers, the game owner, or group members with rank 254 or higher if a group owns the game.
- In live servers, the UserIds listed in `ADMIN_IDS` in `Admin.luau`.

The server checks every command again before running it.

## Balance notes

- Walk speed is `22 + 1.3·√Speed`, with the bonus capped at 130. At 400 Speed that is ≈48 studs/s, at 2,000 Speed ≈80, and at 6,000 Speed ≈123.
- Passive online Speed (every 5 s) is `max(1, ⌊trainRate·0.5 + level·0.2⌋)`.
- Pet income is multiplied by `ProgressIncomeMult(level, speed)`: ×1 at the start, about ×3 at level 50 with 20k Speed.
- Offline income: 30% of income per second, for at most 8 hours.

## Still needed from the owner

- **Marketplace IDs**: every game pass and developer product in `GameConfig.Monetization` has `MarketplaceId = 0`. Create them on the Roblox dashboard, enter the IDs, and set `LivePurchasesEnabled`. Until then, nobody can use the paid ×1.5/×2/×3 treadmills in live games; they only work as mock purchases in Studio.
