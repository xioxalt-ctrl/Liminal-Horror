--!strict
-- Path:     ReplicatedStorage.Simulation (ModuleScript)
-- Purpose:  The one entry point for predicted gameplay under Server Authority.
--           Its Client and Server child Scripts each call Start() once.
-- Depends:  Workspace.AuthorityMode = Server; the group modules listed in GROUPS.
-- Mechanics do not go here. They go in a group module.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local CONTEXT_NAME = "GameplayContext"

-- Group modules, in the order they run each step.
local GROUPS: { any } = {
	require(script.PlayerMovement),
	require(script.PlayerFlashlight),
}

local Simulation = {}

-- Server only: gives a player one InputContext holding every group's actions.
-- It must live under the Player so the engine sends its state to the server.
local function ensureInputContext(player: Player)
	if player:FindFirstChild(CONTEXT_NAME) then
		return
	end
	local context = Instance.new("InputContext")
	context.Name = CONTEXT_NAME
	for _, group in GROUPS do
		for _, spec in group.Actions or {} do
			local action = Instance.new("InputAction")
			action.Name = spec.Name
			action.Type = spec.Type
			for _, keyCode in spec.Keys do
				local binding = Instance.new("InputBinding")
				binding.KeyCode = keyCode
				binding.Parent = action
			end
			action.Parent = context
		end
	end
	context.Parent = player
end

local function checkActionNames()
	local seen: { [string]: boolean } = {}
	for _, group in GROUPS do
		for _, spec in group.Actions or {} do
			assert(not seen[spec.Name], `Two groups declare the action {spec.Name}`)
			assert(spec.Name ~= "JumpAction", "JumpAction is a built-in action name")
			seen[spec.Name] = true
		end
	end
end

-- Runs on the client and the server, and again whenever the client resimulates.
local function simulate(deltaTime: number)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character == nil then
			continue
		end
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local context = player:FindFirstChild(CONTEXT_NAME)
		if root == nil or humanoid == nil or context == nil then
			continue -- still loading: skip this step, never wait here
		end
		-- On a client, other players are not predicted. The server handles them.
		if RunService:GetPredictionStatus(root) == Enum.PredictionStatus.None then
			continue
		end
		for _, group in GROUPS do
			if group.SimulatePlayer then
				group.SimulatePlayer(player, humanoid, root, context, deltaTime)
			end
		end
	end
	for _, group in GROUPS do
		if group.Simulate then
			group.Simulate(deltaTime)
		end
	end
end

function Simulation.Start()
	checkActionNames()
	for _, group in GROUPS do
		if group.Start then
			group.Start()
		end
	end
	if RunService:IsServer() then
		Players.PlayerAdded:Connect(ensureInputContext)
		for _, player in Players:GetPlayers() do
			ensureInputContext(player)
		end
	end
	RunService:BindToSimulation(simulate)
end

return Simulation
