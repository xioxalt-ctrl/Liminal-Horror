--!strict
-- Path:     ServerScriptService.Services.FlashlightService (ModuleScript)
-- Purpose:  Shares where each player is looking, so teammates see their beam point the right way.
-- Depends:  Server Authority (Player:GetCameraState), PlayerFlashlight, FlashlightController

local Players = game:GetService("Players")

local FlashlightService = {}

function FlashlightService.Init() end

function FlashlightService.Start()
	task.spawn(function()
		while true do
			task.wait(0.1)
			for _, player in Players:GetPlayers() do
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				if character and root and root:GetAttribute("IsFlashlightOn") == true then
					character:SetAttribute("LookDirection", player:GetCameraState().CFrame.LookVector)
				end
			end
		end
	end)
end

return FlashlightService
