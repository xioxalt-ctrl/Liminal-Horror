# Team Create workflow

Use Rojo 7.8.1 with place 73004950344447. Run rojo serve from this directory. Only one teammate should connect a sync server to the shared place at a time. Disconnect before switching branches or handing off.

Preview changes before connecting. Expect LiminalHorror folders in ServerScriptService, ReplicatedStorage and StarterPlayerScripts. Cancel if unrelated changes appear. Keep maps, terrain and lighting in Studio.

Use src/server for .server.luau scripts, src/client for .client.luau scripts and src/shared for shared .luau modules. Keep secrets out of replicated code. Edit managed scripts on disk. Unknown instances are preserved, so review stale files after renaming or removing scripts.

Use separate Git branches and review changes before merging. Sync the agreed version from one machine. Git only tracks files checked into this repository.
