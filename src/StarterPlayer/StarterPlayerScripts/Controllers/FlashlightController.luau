--!strict
-- Path:     StarterPlayer.StarterPlayerScripts.Controllers.FlashlightController (ModuleScript)
-- Purpose:  Draws every player's beam. Yours follows the camera; teammates' follow the LookDirection
--           attribute that FlashlightService puts on their character.
-- Depends:  FlashlightConfig, PlayerFlashlight attributes, FlashlightService

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local FlashlightConfig = require(game:GetService("ReplicatedStorage").Shared.Config.FlashlightConfig)

local FlashlightController = {}
local beams: { [Player]: { Part: Part, Light: SpotLight } } = {}

local function getBeam(player: Player)
	local beam = beams[player]
	if beam == nil then
		local part = Instance.new("Part")
		part.Name = "FlashlightBeam"
		part.Size = Vector3.one * 0.1
		part.Transparency = 1
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Front
		light.Range = FlashlightConfig.Range
		light.Angle = FlashlightConfig.Angle
		light.Color = Color3.fromRGB(255, 246, 225)
		light.Shadows = player == Players.LocalPlayer
		light.Parent = part
		part.Parent = workspace
		beam = { Part = part, Light = light }
		beams[player] = beam
	end
	return beam
end

local function update(deltaTime: number)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local head = character and character:FindFirstChild("Head") :: BasePart?
		local beam = getBeam(player)
		local isOn = root ~= nil and head ~= nil and root:GetAttribute("IsFlashlightOn") == true
		if isOn and character and root and head then
			local battery = (root:GetAttribute("Battery") :: number?) or 0
			local target: CFrame
			if player == Players.LocalPlayer then
				target = workspace.CurrentCamera.CFrame * CFrame.new(0.5, -0.5, 0)
			else
				local look = (character:GetAttribute("LookDirection") :: Vector3?) or head.CFrame.LookVector
				target = CFrame.lookAlong(head.Position + look, look)
			end
			-- The light lags slightly behind the view, like something held in a hand.
			local rotation = beam.Part.CFrame.Rotation:Lerp(target.Rotation, 1 - math.exp(-14 * deltaTime))
			beam.Part.CFrame = rotation + target.Position
			local flicker = if battery < FlashlightConfig.LowBattery and math.random() < 0.08 then 0.25 else 1
			beam.Light.Brightness = FlashlightConfig.Brightness * flicker
		end
		beam.Light.Enabled = isOn
	end
end

function FlashlightController.Init() end

function FlashlightController.Start()
	RunService:BindToRenderStep("FlashlightController", Enum.RenderPriority.Camera.Value + 2, update)
	Players.PlayerRemoving:Connect(function(player)
		if beams[player] then
			beams[player].Part:Destroy()
			beams[player] = nil
		end
	end)
end

return FlashlightController
