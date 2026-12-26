--!strict
-- Path:     ServerScriptService.Enemies.Definitions.TheTemp (ModuleScript)
-- Purpose:  Numbers for the first enemy. Copy this file to make another one.
-- Depends:  nothing

return table.freeze({
	Name = "TheTemp",
	WanderSpeed = 6.5,
	InvestigateSpeed = 9,
	ChaseSpeed = 14, -- faster than walking (10), slower than sprinting (17)
	HearingMultiplier = 1,
	SightRange = 42,
	SightAngle = 65, -- degrees either side of where it faces
	FlashlightSightMultiplier = 1.5, -- a lit flashlight is seen from further away
	TimeToNotice = 0.6, -- seconds of clear sight before it gives chase
	LoseSightTime = 4,
	SearchTime = 12,
	RestTime = 20, -- ignores everything for this long after catching someone
	CatchDistance = 3.6,
	SilenceRadius = 24, -- ceiling lights this close go dark
})
