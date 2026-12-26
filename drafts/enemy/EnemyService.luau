--!strict
-- Path:     ServerScriptService.Services.EnemyService (ModuleScript)
-- Purpose:  Creates the enemy once the power is on, runs it, and kills the lights around it.
-- Depends:  EnemyBrain, TheTemp, NoiseService, RunState, tags EnemySpawn, LightBank

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyBrain = require(ServerScriptService.Enemies.EnemyBrain)
local TheTemp = require(ServerScriptService.Enemies.Definitions.TheTemp)
local NoiseService = require(script.Parent.NoiseService)

local STEP = 0.1
local FIRST_APPEARANCE_DELAY = 20 -- seconds after the power returns
local WALK_ANIMATION = "rbxassetid://507777826" -- Roblox's default R15 walk

local EnemyService = {}
local runState = game:GetService("ReplicatedStorage"):WaitForChild("RunState")
local brain: any = nil

local function buildModel(definition: any): Model
	local skin = Color3.fromRGB(18, 18, 20)
	local description = Instance.new("HumanoidDescription")
	for _, property in { "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" } do
		(description :: any)[property] = skin
	end
	description.WidthScale = 0.75
	description.DepthScale = 0.75
	local model = Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
	model.Name = definition.Name
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	for _, item in model:GetDescendants() do
		if item:IsA("Decal") then
			item:Destroy() -- no face
		elseif item:IsA("BasePart") then
			item.Material = Enum.Material.Fabric
		end
	end
	return model
end

local function spawnEnemy()
	local model = buildModel(TheTemp)
	local spawnPoint = CollectionService:GetTagged("EnemySpawn")[1] :: BasePart
	model:PivotTo(CFrame.new(spawnPoint.Position + Vector3.new(0, 2.5, 0)))
	model.Parent = workspace.Runtime
	brain = EnemyBrain.new(model, TheTemp)

	local animation = Instance.new("Animation")
	animation.AnimationId = WALK_ANIMATION
	local animator = brain.Humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", brain.Humanoid)
	local track = animator:LoadAnimation(animation)
	track.Looped = true
	brain.Humanoid.Running:Connect(function(speed)
		if speed > 0.5 then
			if not track.IsPlaying then
				track:Play()
			end
			track:AdjustSpeed(speed / 14)
		else
			track:Stop()
		end
	end)
end

local function suppressLights(position: Vector3?)
	for _, bank in CollectionService:GetTagged("LightBank") do
		local isNear = position ~= nil and ((bank :: Model):GetPivot().Position - position).Magnitude < TheTemp.SilenceRadius
		if (bank:GetAttribute("IsSuppressed") == true) ~= isNear then
			bank:SetAttribute("IsSuppressed", isNear)
		end
	end
end

local function removeEnemy()
	if brain then
		brain.Model:Destroy()
		brain = nil
		suppressLights(nil)
	end
end

function EnemyService.Init()
	NoiseService.Subscribe(function(position, range, player)
		if brain then
			brain:Hear(position, range, player)
		end
	end)
end

function EnemyService.Start()
	local powerOnAt = math.huge
	runState:GetAttributeChangedSignal("IsPowerOn"):Connect(function()
		powerOnAt = if runState:GetAttribute("IsPowerOn") == true then os.clock() else math.huge
	end)
	task.spawn(function()
		while true do
			local deltaTime = task.wait(STEP)
			if runState:GetAttribute("IsPowerOn") ~= true or runState:GetAttribute("HasEnded") == true then
				removeEnemy()
			elseif brain == nil then
				if os.clock() - powerOnAt > FIRST_APPEARANCE_DELAY then
					spawnEnemy()
				end
			else
				local ok, message = pcall(brain.Step, brain, deltaTime)
				if not ok then
					warn(`[EnemyService] {message}`)
				end
				suppressLights(brain.Root.Position)
			end
		end
	end)
end

return EnemyService
