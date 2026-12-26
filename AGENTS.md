# Working on Liminal Horror

First-person, 1-4 player Roblox horror game. The first playable version is one environment, the Endless Office.
Killian decides. Claude built what is listed under Status. ChatGPT (GPT-6) continues the coding from here.
**A coworker owns the enemy.** Do not build one. See "Connecting the enemy".

## Source of truth
The Roblox Studio place is the source of truth. `src/` is a copy of its scripts, exported after each finished step.
Editing a file here does not change the game. Propose changes in a pull request or an issue, and they get applied and tested in Studio.

`src/` mirrors the Studio tree: `src/ServerScriptService/Main.server.luau` is `ServerScriptService.Main`.
`init.luau` is a ModuleScript that has children. `Simulation/Client.client.luau` and `Simulation/Server.server.luau`
are both Scripts, with RunContext set to Client and Server.

## Rules
1. Each module has one owner. Suggest changes to someone else's module and do not rewrite it.
2. Agree on function names and types before either side writes the code behind them.
3. A handoff has the full script, its Studio path, its dependencies, the attributes and remotes it uses, and how to test it.
4. Every script starts with `--!strict` and a header giving Path, Purpose and Depends.
5. Numbers someone might tune go in `ReplicatedStorage.Shared.Config`.
6. Build one system at a time. Do not replace a working system without explaining why.

## Architecture
- Server Authority is on (`Workspace.AuthorityMode = Server`). Predicted movement lives only in `ReplicatedStorage.Simulation`,
  and its state is stored in attributes on the HumanoidRootPart.
- The game uses no client-to-server RemoteEvents. Input arrives through InputActions under the Player, and interactions through ProximityPrompts.
- Anything solid is the same for every player. Only cosmetic effects may differ per player.
- Server modules (`...Service`) and client modules (`...Controller`) expose `Init()` and `Start()`, and are listed in `Main` or `ClientMain`.
- To add an interactable, add a handler module under `InteractionService`. `DoorInteraction` is the example.

## Status (2026-12-26, place version 10)
| Part | State |
| --- | --- |
| Movement, stamina, crouch, first-person camera | Done. Tested with 2 simulated players at about 120 ms ping |
| Interaction and doors | Done. Tested the same way. Furniture was later allowed to be reached over; that change is only tested solo |
| Office map, lighting, 5 impossible rooms | Done in simple blocks. Every patrol point can be reached from the spawn |
| Flashlight, battery, HUD (stamina, battery, objective, badge, documents) | Built. Battery pickup tested solo. Beams seen by teammates are not tested |
| Objective, badges, exit, ending, reset | Done. Full run and reset tested solo. Not tested with 2 or more players |
| Changing corridor and hidden room | Done. Both swaps happened unseen in a solo run. Not tested with 2 or more players |
| Being caught (`RunFlowService.CatchPlayer`) | Works when called from a test script (solo): badge dropped, battery halved, moved to the break room, second call ignored. Nothing calls it until there is an enemy |
| Noise (`NoiseService`) | Door noise reaches a listener. Footstep noise is written but not tested |
| Enemy | **Coworker.** Not in the game |

### What is left, in order
1. Connect the coworker's enemy and test being caught.
2. Test everything above with 2 to 4 players and simulated lag.
3. `DirectorService`: picks when events happen, never two at once, and leaves quiet gaps. First events: lights go out behind a player,
   and a still figure only one player sees (`FigureSpot` markers are placed). The longer corridor exists already.
4. Sound: light hum that stops near the enemy, footsteps by speed, doors, breaker, reader, page, distant office noises. There is no sound at all yet.
5. Touch buttons for sprint, crouch and flashlight. Crouch animation. Same avatar height for everyone, because tall avatars may not fit under desks.
6. Better models and textures in place of the blocks, then tuning.

Killian has to do this one: set max players to 4 on the Creator Dashboard. Scripts cannot.

## How a run works
Spawn in the start office, restore power at `Breaker_01` (south-east), take the right badge, use it at `BadgeReader_01`, leave by the stairwell.
The right badge is **M. Vale**: on the seating plan, missing from the staff list. Restoring power opens the hidden room. Taking the right badge makes the south corridor longer.
Controls: Shift sprint, C or Ctrl crouch, F flashlight, E interact.

Impossible rooms: Lightwell (west), UpsideDownOffice and ShrinkingCorridor (east), Records (south of the break room), ClockWall (end of the north corridor, one clock says 3:08).

## Connecting the enemy
Put the code in `ServerScriptService.Enemies`, with a small `Services.EnemyService` (`Init`, `Start`) added to the end of `SERVICE_ORDER` in `Main`. Everything runs on the server.

| Need | Use |
| --- | --- |
| When to appear | `ReplicatedStorage.RunState` attributes `IsPowerOn` (true: may appear) and `HasEnded` (true: remove it). `IsPowerOn` goes back to false on reset |
| Hear | `NoiseService.Subscribe(function(position, range, player) end)`. `player` is nil for doors. Ranges are in `NoiseConfig` |
| Skip safe players | `RunFlowService.IsSafe(player)` is true just after a catch and during the ending |
| Catch | `RunFlowService.CatchPlayer(player)`. It does the blackout, drops the badge, halves the battery and moves the player. The enemy does nothing else to them |
| Open doors | `DoorInteraction.SetOpen(door, true, enemyPosition)` on models tagged `Door`. Skip `IsLocked` ones. Set the door's `OpenedByEnemy` attribute to true first and clear it after, so it does not hear itself |
| Find a path | Doors have a PathfindingModifier labelled `Door`. Pass `Costs = { Door = 2 }`. Humanoid with PathfindingService and `MoveTo` works under Server Authority |
| Places | Tags `PatrolPoint` and `EnemySpawn` |
| Darken lights nearby | Set `IsSuppressed` on models tagged `LightBank` |
| See the player | HumanoidRootPart attributes `IsFlashlightOn`, `IsCrouching`, `IsSprinting` |
| Where to put it | `Workspace.Runtime` |

Speeds to design around: walk 10, sprint 17, crouch 5. `drafts/enemy` has a working draft Claude wrote before the coworker took this over.
It patrolled the map for 40 seconds in one solo test. Hearing, chasing and catching were not tested. Use it, or ignore it.

## What is only in Studio
- The map's parts. `OfficeBuilder` then `LandmarksBuilder` (in `ServerStorage.Tools`) rebuild them, except the two folders below.
- `Map.Office.Interactables` and `Map.Office.Markers`: positions, tags and attributes are copied in `studio-data/interactables-and-markers.json`.
- Lighting settings (dark, yellow haze), the RemoteEvents `PlayerCaught` and `DocumentOpened` (both server to client), `RunState`, and Workspace settings such as Server Authority.

After running `OfficeBuilder`, always run `LandmarksBuilder`. Rebuilding discards hand edits to the map.

## Traps
- With Server Authority on, string attributes hold 50 characters at most. Long text goes in a module, as in `DocumentText`.
- Prompts only trigger when they are on screen, so test scripts must turn the camera to the object first.
- Multiplayer tests open one window per player on Killian's computer. Ask first.
