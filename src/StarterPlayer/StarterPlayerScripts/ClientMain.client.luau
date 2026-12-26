--!strict
-- Path:     StarterPlayer.StarterPlayerScripts.ClientMain (LocalScript)
-- Purpose:  Starts every client controller in a fixed order: all Init() first, then all Start().
-- Depends:  the ModuleScripts named in CONTROLLER_ORDER, inside the Controllers folder beside this script.

local controllers = script.Parent:WaitForChild("Controllers")

-- Add a controller's name here when its module exists.
local CONTROLLER_ORDER: { string } = { "CameraController", "DoorController", "FlashlightController", "LightController", "HudController" }

local loaded: { any } = {}
for _, name in CONTROLLER_ORDER do
	table.insert(loaded, (require :: any)(controllers:WaitForChild(name)))
end
for _, controller in loaded do
	controller.Init()
end
for _, controller in loaded do
	controller.Start()
end
