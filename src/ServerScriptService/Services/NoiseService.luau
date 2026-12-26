--!strict
-- Path:     ServerScriptService.Services.NoiseService (ModuleScript)
-- Purpose:  Turns movement and doors into noises that enemies can hear.
-- Depends:  NoiseConfig, PlayerMovement attributes, Door IsOpen attribute

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local NoiseConfig = require(game:GetService("ReplicatedStorage").Shared.Config.NoiseConfig)

export type Listener = (position: Vector3, range: number, player: Player?) -> ()

local NoiseService = {}
local listeners: { Listener } = {}

function NoiseService.Subscribe(listener: Listener)
	table.insert(listeners, listener)
end

function NoiseService.Emit(position: Vector3, range: number, player: Player?)
	for _, listener in listeners do
		listener(position, range, player)
	end
end

local function watchDoor(door: Instance)
	if not door:IsDescendantOf(workspace) then
		return
	end
	door:GetAttributeChangedSignal("IsOpen"):Connect(function()
		-- The enemy sets OpenedByEnemy, so that it does not investigate itself.
		if door:GetAttribute("OpenedByEnemy") ~= true then
			NoiseService.Emit((door :: Model):GetPivot().Position, NoiseConfig.Door, nil)
		end
	end)
end

function NoiseService.Init() end

function NoiseService.Start()
	for _, door in CollectionService:GetTagged("Door") do
		watchDoor(door)
	end
	task.spawn(function()
		while true do
			task.wait(0.4)
			for _, player in Players:GetPlayers() do
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root and (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude > 2 then
					local range = if root:GetAttribute("IsSprinting") == true
						then NoiseConfig.Sprint
						elseif root:GetAttribute("IsCrouching") == true then NoiseConfig.Crouch
						else NoiseConfig.Walk
					NoiseService.Emit(root.Position, range, player)
				end
			end
		end
	end)
end

return NoiseService
