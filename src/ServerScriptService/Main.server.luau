--!strict
-- Path:     ServerScriptService.Main (Script)
-- Purpose:  Starts every server service in a fixed order: all Init() first, then all Start().
-- Depends:  the ModuleScripts named in SERVICE_ORDER, inside ServerScriptService.Services.

local services = script.Parent:WaitForChild("Services")

-- Add a service's name here when its module exists.
local SERVICE_ORDER: { string } = {
	"LayoutService",
	"RunFlowService",
	"InteractionService",
	"FlashlightService",
	"NoiseService",
}

local loaded: { any } = {}
for _, name in SERVICE_ORDER do
	table.insert(loaded, (require :: any)(services:WaitForChild(name)))
end
for _, service in loaded do
	service.Init()
end
for _, service in loaded do
	service.Start()
end
