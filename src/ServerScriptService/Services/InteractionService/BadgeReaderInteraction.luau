--!strict
-- Path:     ServerScriptService.Services.InteractionService.BadgeReaderInteraction (ModuleScript)
-- Purpose:  The reader beside the stairwell door.
-- Depends:  InteractionService, RunFlowService

local RunFlowService = require(script.Parent.Parent.RunFlowService)

local BadgeReaderInteraction = { Tag = "BadgeReader" }

function BadgeReaderInteraction.GetPromptParent(object: Instance): BasePart
	return object :: BasePart
end

function BadgeReaderInteraction.GetPromptText(object: Instance): (string, string)
	return "Use badge", (object:GetAttribute("Message") :: string?) or "Reader: no power"
end

function BadgeReaderInteraction.Interact(player: Player, object: Instance)
	RunFlowService.UseBadge(player, object)
end

return BadgeReaderInteraction
