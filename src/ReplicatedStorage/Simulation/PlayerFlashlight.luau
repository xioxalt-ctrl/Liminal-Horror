--!strict
-- Path:     ReplicatedStorage.Simulation.PlayerFlashlight (ModuleScript)
-- Purpose:  Flashlight on/off and battery drain, predicted on the client and decided by the server.
-- Depends:  FlashlightConfig; called by ReplicatedStorage.Simulation.
-- Attributes on the HumanoidRootPart: IsFlashlightOn, Battery, FlashlightWasHeld.
-- Server scripts may add to Battery (pickups). Nothing else may write these.

local FlashlightConfig = require(game:GetService("ReplicatedStorage").Shared.Config.FlashlightConfig)

local PlayerFlashlight = {}

PlayerFlashlight.Actions = {
	{ Name = "FlashlightAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.F, Enum.KeyCode.ButtonY } },
}

function PlayerFlashlight.SimulatePlayer(_player: Player, _humanoid: Humanoid, root: BasePart, context: Instance, deltaTime: number)
	local action = context:FindFirstChild("FlashlightAction") :: InputAction?
	local held = action ~= nil and action:GetState() == true
	local wasHeld = root:GetAttribute("FlashlightWasHeld") == true
	local isOn = root:GetAttribute("IsFlashlightOn") == true
	local battery = (root:GetAttribute("Battery") :: number?) or FlashlightConfig.MaxBattery

	if held and not wasHeld then
		isOn = not isOn
	end
	if isOn then
		battery = math.max(0, battery - FlashlightConfig.DrainPerSecond * deltaTime)
	end
	if battery <= 0 then
		isOn = false
	end

	root:SetAttribute("FlashlightWasHeld", held)
	root:SetAttribute("IsFlashlightOn", isOn)
	root:SetAttribute("Battery", battery)
end

return PlayerFlashlight
