--!strict
-- Path:     ReplicatedStorage.Shared.Config.NoiseConfig (ModuleScript)
-- Purpose:  How far away each sound can be heard by an enemy, in studs.
-- Depends:  nothing
return table.freeze({
	Sprint = 55,
	Walk = 20,
	Crouch = 4,
	Door = 34,
	WallMuffle = 0.7, -- hearing range is multiplied by this when a wall is in the way
})
