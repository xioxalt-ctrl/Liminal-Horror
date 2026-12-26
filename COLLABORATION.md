# Team Create and Rojo

Studio is authoritative. Follow [AGENTS.md](AGENTS.md) and export each tested step to src. Use a branch for review. Editing GitHub does not update Team Create.

## Verify the script snapshot

From the repository root with Rojo 7.8.1, run `rojo build default.project.json -o check.rbxlx`. This creates a script-only place. Never publish it over the shared game. It omits the map, tags, server authority settings and camera settings.

The main project maps ServerScriptService and StarterPlayerScripts with legacy script classes. The nested replicated.project.json uses modern run contexts so Simulation.Client and Simulation.Server are Scripts. Keep both project files together. When adding new services, check that the build includes them.

## Optional live sync

Use only after coordinating with the Studio integrator. Export current Studio changes first, compare with Git and resolve differences. Run `rojo serve default.project.json` from one machine. Preview changes in the plugin on port 34872 for place 73004950344447. Cancel unexpected replacements or deletions. Disconnect before changing branches. Rojo can overwrite newer Studio scripts.
