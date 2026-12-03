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
| `Village.luau` | **Jinglewild Christmas Market** at the end of the track (Z 4880–5200). It has stalls, light strings, a big tree, a skating rink, a carousel and braziers. The *Hot Cocoa* stall gives a speed boost; the *Ornaments* stall opens Holiday Styles. |
| `Life.luau` | Server NPCs: vendors, shoppers, carolers, hub strollers and joggers on the loop. They use their own collision group, so they never block players. |
| `Ambient.luau` (client) | Field of view and wind streaks scale with real running speed. Bird flocks fly over the map. |

## Balance notes

- Walk speed is `22 + 1.3·√Speed`, with the bonus capped at 130. At 400 Speed that is ≈48 studs/s, at 2,000 Speed ≈80, and at 6,000 Speed ≈123.
- Passive online Speed (every 5 s) is `max(1, ⌊trainRate·0.5 + level·0.2⌋)`.
- Pet income is multiplied by `ProgressIncomeMult(level, speed)`: ×1 at the start, about ×3 at level 50 with 20k Speed.
- Offline income: 30% of income per second, for at most 8 hours.

## Still needed from the owner

- **Marketplace IDs**: every game pass and developer product in `GameConfig.Monetization` has `MarketplaceId = 0`. Create them on the Roblox dashboard, enter the IDs, and set `LivePurchasesEnabled`. Until then, nobody can use the paid ×1.5/×2/×3 treadmills in live games; they only work as mock purchases in Studio.
