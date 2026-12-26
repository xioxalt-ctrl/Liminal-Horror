--!strict
-- Path:     ReplicatedStorage.Shared.Config.InteractionConfig (ModuleScript)
-- Purpose:  Tunable numbers for interactions and doors. Distances are studs, times are seconds.
-- Depends:  nothing

local InteractionConfig = {
	MaxDistance = 8, -- how close a player must be for the prompt to show
	DistanceTolerance = 3, -- extra distance the server allows, to be fair to laggy players
	Cooldown = 0.5, -- one object ignores further use for this long, so two players cannot undo each other

	DoorOpenAngle = 95, -- degrees
	DoorSwingTime = 0.45,
}

return table.freeze(InteractionConfig)
