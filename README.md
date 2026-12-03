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
`World.luau`, `Style.luau`, `HubDecor.luau`, `TrackBuilder.luau` and `Village.luau`.
