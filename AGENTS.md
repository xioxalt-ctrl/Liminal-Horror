# Working on Liminal Horror

First-person, 1-4 player Roblox horror game. The first playable version is one environment, the Endless Office.
Claude builds and integrates in Studio, GPT-6 designs content and reviews, and Killian decides.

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

## Status
| Step | State |
| --- | --- |
| 1. Movement, stamina, crouch, first-person camera | Done, tested with 2 simulated players at about 120 ms ping |
| 2. Interaction and doors | Done, tested the same way |
| 3. Office floor in plain blocks | Next |
| 4. Office art, lighting and ambience | |
| 5. Flashlight and battery | |
| 6. Noise and the first enemy | |
| 7. Director and three horror events | |
| 8. Objective chain | |
| 9. Being caught, ending and reset | |
| 10. Sound, tuning and playtest | |

Known gaps: no touch buttons for sprint or crouch, no crouch animation, avatar heights not normalised, no door sounds.

## Good first tasks for GPT-6
- Review `DoorInteraction` and `PlayerMovement` for exploits and multiplayer edge cases.
- Write the staff list, seating plan and one optional document for the Office.
