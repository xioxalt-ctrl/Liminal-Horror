--!strict
-- Path:     ServerScriptService.Services.InteractionService.PickupInteraction (ModuleScript)
-- Purpose:  Batteries and badges. A player carries one badge at a time; taking another puts the old one back.
-- Depends:  InteractionService, FlashlightConfig, RunFlowService

-- A pickup is a Part tagged "Pickup" with ItemType ("Battery" or "Badge"), IsAvailable, and OwnerName for badges.

local FlashlightConfig = require(game:GetService("ReplicatedStorage").Shared.Config.FlashlightConfig)
local RunFlowService = require(script.Parent.Parent.RunFlowService)

local PickupInteraction = { Tag = "Pickup" }

function PickupInteraction.GetPromptParent(object: Instance): BasePart
	return object :: BasePart
end

function PickupInteraction.GetPromptText(object: Instance): (string, string)
	if object:GetAttribute("ItemType") == "Badge" then
		return "Take", `Badge: {object:GetAttribute("OwnerName")}`
	end
	return "Take", "Battery"
end

function PickupInteraction.Interact(player: Player, object: Instance)
	if object:GetAttribute("ItemType") == "Badge" then
		RunFlowService.TakeBadge(player, object :: BasePart)
		return
	end
	local root = (player.Character :: Model):FindFirstChild("HumanoidRootPart") :: BasePart
	local battery = (root:GetAttribute("Battery") :: number?) or FlashlightConfig.MaxBattery
	if battery > FlashlightConfig.MaxBattery - 5 then
		return -- do not waste it
	end
	root:SetAttribute("Battery", math.min(FlashlightConfig.MaxBattery, battery + FlashlightConfig.PickupAmount))
	RunFlowService.SetPickupAvailable(object :: BasePart, false)
end

return PickupInteraction
