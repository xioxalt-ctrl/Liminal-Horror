--!strict
-- Path:     ReplicatedStorage.Shared.Config.MovementConfig (ModuleScript)
-- Purpose:  Every tunable number for player movement and the first-person camera.
-- Depends:  nothing
-- Speeds are studs per second, times are seconds, stamina is 0 to MaxStamina.

local MovementConfig = {
	WalkSpeed = 10,
	SprintSpeed = 17,
	CrouchSpeed = 5,

	MaxStamina = 100,
	StaminaDrainPerSecond = 18, -- about 5.5 s of sprinting from full
	StaminaRegenPerSecond = 12, -- about 8 s from empty to full
	StaminaRegenDelay = 1.25, -- wait after sprinting before stamina returns
	StaminaRecoverThreshold = 25, -- once empty, sprint stays locked until this much is back

	CrouchDrop = 1.6, -- how far the body lowers, in studs
	MinHipHeight = 0.2, -- never lower than this, whatever the avatar's size
	StandClearance = 0.3, -- extra headroom needed before standing up

	-- Camera (cosmetic, client only)
	BaseFieldOfView = 70,
	SprintFieldOfView = 76,
	FieldOfViewResponse = 6,
	BobResponse = 8,
	WalkBobHeight = 0.06,
	SprintBobHeight = 0.12,
	CrouchBobHeight = 0.03,
	BobStrideLength = 5.5, -- studs travelled per step
}

return table.freeze(MovementConfig)
