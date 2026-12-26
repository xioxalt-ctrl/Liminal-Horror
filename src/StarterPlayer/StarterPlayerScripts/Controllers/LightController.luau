--!strict
-- Path:     StarterPlayer.StarterPlayerScripts.Controllers.LightController (ModuleScript)
-- Purpose:  Shows each ceiling light from its attributes. Cosmetic only.
-- Depends:  Models tagged LightBank with a Panel part holding a light named Light.
-- Attributes: IsPowered, IsFlickering, IsSuppressed (true while the enemy stands near it).

local CollectionService = game:GetService("CollectionService")

local LightController = {}
local nextFlickerAt: { [Instance]: number } = {}

local function setLit(bank: Instance, isLit: boolean)
	local panel = bank:FindFirstChild("Panel") :: BasePart?
	local light = panel and panel:FindFirstChild("Light") :: Light?
	if panel and light and light.Enabled ~= isLit then
		light.Enabled = isLit
		panel.Material = if isLit then Enum.Material.Neon else Enum.Material.SmoothPlastic
		panel.Color = if isLit then Color3.fromRGB(255, 248, 214) else Color3.fromRGB(92, 90, 80)
	end
end

function LightController.Init() end

function LightController.Start()
	task.spawn(function()
		while true do
			local now = os.clock()
			for _, bank in CollectionService:GetTagged("LightBank") do
				local isLit = bank:GetAttribute("IsPowered") == true and bank:GetAttribute("IsSuppressed") ~= true
				if isLit and bank:GetAttribute("IsFlickering") == true then
					-- Mostly on, with short uneven dropouts.
					if now >= (nextFlickerAt[bank] or 0) then
						local panel = bank:FindFirstChild("Panel")
						local light = panel and panel:FindFirstChild("Light") :: Light?
						local wasLit = light ~= nil and light.Enabled
						nextFlickerAt[bank] = now + (if wasLit then math.random(4, 14) / 100 else math.random(5, 300) / 100)
						setLit(bank, not wasLit)
					end
				else
					setLit(bank, isLit)
				end
			end
			task.wait(0.05)
		end
	end)
end

return LightController
