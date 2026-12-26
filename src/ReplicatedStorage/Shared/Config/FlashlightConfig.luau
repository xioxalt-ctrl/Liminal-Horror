--!strict
-- Path:     ReplicatedStorage.Shared.Config.FlashlightConfig (ModuleScript)
-- Purpose:  Tunable flashlight numbers. Battery is 0 to MaxBattery.
-- Depends:  nothing
return table.freeze({
	MaxBattery = 100,
	DrainPerSecond = 0.55, -- about 3 minutes of light
	PickupAmount = 40,
	LowBattery = 20, -- the beam starts to flicker below this
	Range = 55,
	Angle = 48,
	Brightness = 3.2,
})
