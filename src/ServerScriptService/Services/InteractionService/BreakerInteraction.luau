--!strict
-- Path:     ServerScriptService.Services.InteractionService.BreakerInteraction (ModuleScript)
-- Purpose:  The breaker box that restores power.
-- Depends:  InteractionService, RunFlowService

local RunFlowService = require(script.Parent.Parent.RunFlowService)

local BreakerInteraction = { Tag = "Breaker" }

function BreakerInteraction.GetPromptParent(object: Instance): BasePart
	return object :: BasePart
end

function BreakerInteraction.GetPromptText(_object: Instance): (string, string)
	return "Restore power", "Breaker box"
end

function BreakerInteraction.Interact(_player: Player, _object: Instance)
	RunFlowService.RestorePower()
end

return BreakerInteraction
