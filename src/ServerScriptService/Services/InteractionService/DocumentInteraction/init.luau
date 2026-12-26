--!strict
-- Path:     ServerScriptService.Services.InteractionService.DocumentInteraction (ModuleScript)
-- Purpose:  Readable pages. The text is in DocumentText, keyed by the Part's name.
-- Depends:  InteractionService, Remotes.DocumentOpened, HudController on the client

local documentOpened = game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("DocumentOpened") :: RemoteEvent

local DocumentText = require(script.DocumentText)

local DocumentInteraction = { Tag = "Document" }

function DocumentInteraction.GetPromptParent(object: Instance): BasePart
	return object :: BasePart
end

function DocumentInteraction.GetPromptText(_object: Instance): (string, string)
	return "Read", "Paper"
end

function DocumentInteraction.Interact(player: Player, object: Instance)
	local page = DocumentText[object.Name]
	if page then
		documentOpened:FireClient(player, page.Title, page.Body)
	else
		warn(`[DocumentInteraction] no text for {object.Name}`)
	end
end

return DocumentInteraction
