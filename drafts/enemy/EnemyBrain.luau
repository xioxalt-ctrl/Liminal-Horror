--!strict
-- Path:     ServerScriptService.Enemies.EnemyBrain (ModuleScript)
-- Purpose:  One enemy's senses, states and movement. Works for any definition.
-- Depends:  a definition module, NoiseConfig, RunFlowService, DoorInteraction, tags PatrolPoint, Door

-- States: Wander -> Investigate (heard something) -> Search -> Wander
--         any -> Chase (clear sight) -> Search (lost them) -> Wander
--         Chase -> Rest (caught someone) -> Wander
-- To add a state, add a function to STATES and move to it with setState().

local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local NoiseConfig = require(game:GetService("ReplicatedStorage").Shared.Config.NoiseConfig)
local RunFlowService = require(ServerScriptService.Services.RunFlowService)
local DoorInteraction = require(ServerScriptService.Services.InteractionService.DoorInteraction)

local FLAT = Vector3.new(1, 0, 1)
local EnemyBrain = {}
EnemyBrain.__index = EnemyBrain

function EnemyBrain.new(model: Model, definition: any): any
	local self = setmetatable({
		Model = model,
		Definition = definition,
		Humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid,
		Root = model:FindFirstChild("HumanoidRootPart") :: BasePart,
		State = "Wander",
		StateSince = os.clock(),
		Goal = nil :: Vector3?,
		LastHeard = nil :: Vector3?,
		LastSeen = nil :: Vector3?,
		LastSeenAt = 0,
		Target = nil :: Player?,
		NoticedFor = 0,
		_waypoints = {} :: { PathWaypoint },
		_index = 1,
		_pathGoal = nil :: Vector3?,
		_isComputing = false,
		_nextPathAt = 0,
		_stuckSince = os.clock(),
		_stuckPosition = Vector3.zero,
		_path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5.5, AgentCanJump = false, Costs = { Door = 2 } }),
	}, EnemyBrain)
	return self
end

function EnemyBrain._setState(self: any, state: string)
	self.State = state
	self.StateSince = os.clock()
	self.Goal = nil
	self.Model:SetAttribute("State", state)
end

function EnemyBrain._isClear(self: any, target: Vector3, character: Model?): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = if character then { self.Model, character } else { self.Model }
	params.RespectCanCollide = true
	local eye = self.Root.Position + Vector3.new(0, 1.6, 0)
	local hit = workspace:Raycast(eye, target - eye, params)
	return hit == nil or hit.Instance.Transparency > 0.1
end

-- Called for every noise in the building.
function EnemyBrain.Hear(self: any, position: Vector3, range: number, player: Player?)
	if self.State == "Rest" or self.State == "Chase" or (player and RunFlowService.IsSafe(player)) then
		return
	end
	local reach = range * self.Definition.HearingMultiplier
	if not self:_isClear(position, player and player.Character) then
		reach *= NoiseConfig.WallMuffle
	end
	if (position - self.Root.Position).Magnitude <= reach then
		self.LastHeard = position
		if self.State ~= "Investigate" then
			self:_setState("Investigate")
		end
	end
end

function EnemyBrain._findVisiblePlayer(self: any): (Player?, Vector3?)
	local best: Player?, bestPosition: Vector3?, bestDistance = nil, nil, math.huge
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local head = character and character:FindFirstChild("Head") :: BasePart?
		if character == nil or root == nil or head == nil or RunFlowService.IsSafe(player) then
			continue
		end
		local offset = root.Position - self.Root.Position
		local range = self.Definition.SightRange
		if root:GetAttribute("IsFlashlightOn") == true then
			range *= self.Definition.FlashlightSightMultiplier
		end
		local isAhead = self.Root.CFrame.LookVector:Angle(offset * FLAT) <= math.rad(self.Definition.SightAngle)
		local isTouching = offset.Magnitude < 7
		if offset.Magnitude < math.min(range, bestDistance) and (isAhead or isTouching or self.Target == player) then
			if self:_isClear(head.Position, character) then
				best, bestPosition, bestDistance = player, root.Position, offset.Magnitude
			end
		end
	end
	return best, bestPosition
end

function EnemyBrain._requestPath(self: any, goal: Vector3)
	if self._isComputing or os.clock() < self._nextPathAt then
		return
	end
	self._isComputing = true
	self._nextPathAt = os.clock() + 0.35
	task.spawn(function()
		local ok = pcall(self._path.ComputeAsync, self._path, self.Root.Position, goal)
		self._isComputing = false
		self._pathGoal = goal
		if ok and self._path.Status == Enum.PathStatus.Success then
			self._waypoints = self._path:GetWaypoints()
			self._index = 2
		else
			self._waypoints = {}
		end
	end)
end

function EnemyBrain._openDoorsNearby(self: any)
	for _, door in CollectionService:GetTagged("Door") do
		if door:GetAttribute("IsOpen") ~= true and door:GetAttribute("IsLocked") ~= true and door:IsDescendantOf(workspace) then
			if ((door :: Model):GetPivot().Position - self.Root.Position).Magnitude < 5.5 then
				door:SetAttribute("OpenedByEnemy", true)
				DoorInteraction.SetOpen(door, true, self.Root.Position)
				task.delay(0.5, door.SetAttribute, door, "OpenedByEnemy", nil)
			end
		end
	end
end

-- Walks toward self.Goal. Returns true on arrival.
function EnemyBrain._move(self: any, speed: number): boolean
	local goal = self.Goal
	if goal == nil then
		return true
	end
	local position = self.Root.Position
	if ((goal - position) * FLAT).Magnitude < 3 then
		self.Humanoid:MoveTo(position)
		return true
	end
	self.Humanoid.WalkSpeed = speed
	if self._pathGoal == nil or (self._pathGoal - goal).Magnitude > 3 or #self._waypoints == 0 then
		self:_requestPath(goal)
	end
	local waypoint = self._waypoints[self._index]
	while waypoint and ((waypoint.Position - position) * FLAT).Magnitude < 2 do
		self._index += 1
		waypoint = self._waypoints[self._index]
	end
	if waypoint then
		self.Humanoid:MoveTo(waypoint.Position)
	end
	self:_openDoorsNearby()

	-- Stuck: no real movement for 3 seconds. Give up on this goal.
	if ((position - self._stuckPosition) * FLAT).Magnitude > 1.5 then
		self._stuckPosition = position
		self._stuckSince = os.clock()
	elseif os.clock() - self._stuckSince > 3 then
		self._stuckSince = os.clock()
		self._waypoints = {}
		self._pathGoal = nil
		return true
	end
	return false
end

local function randomPatrolPoint(near: Vector3?, radius: number?): Vector3?
	local options: { Vector3 } = {}
	for _, point in CollectionService:GetTagged("PatrolPoint") do
		local position = (point :: BasePart).Position
		if near == nil or (position - near).Magnitude < (radius or math.huge) then
			table.insert(options, position)
		end
	end
	return if #options > 0 then options[math.random(#options)] else nil
end

local STATES: { [string]: (self: any) -> () } = {}

function STATES.Wander(self: any)
	self.Goal = self.Goal or randomPatrolPoint()
	if self:_move(self.Definition.WanderSpeed) then
		self.Goal = nil
	end
end

function STATES.Investigate(self: any)
	self.Goal = self.LastHeard
	if self:_move(self.Definition.InvestigateSpeed) then
		self:_setState("Search")
	end
end

function STATES.Search(self: any)
	if os.clock() - self.StateSince > self.Definition.SearchTime then
		self:_setState("Wander")
		return
	end
	self.Goal = self.Goal or randomPatrolPoint(self.LastSeen or self.LastHeard, 45) or randomPatrolPoint()
	if self:_move(self.Definition.InvestigateSpeed) then
		self.Goal = nil
	end
end

function STATES.Chase(self: any)
	if os.clock() - self.LastSeenAt > self.Definition.LoseSightTime then
		self.Target = nil
		self:_setState("Search")
		return
	end
	self.Goal = self.LastSeen
	self:_move(self.Definition.ChaseSpeed)
	local target = self.Target :: Player?
	local root = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if target and root and (root.Position - self.Root.Position).Magnitude < self.Definition.CatchDistance
		and self:_isClear(root.Position, target.Character)
	then
		RunFlowService.CatchPlayer(target)
		self.Target = nil
		self:_setState("Rest")
	end
end

function STATES.Rest(self: any)
	if os.clock() - self.StateSince > self.Definition.RestTime then
		self:_setState("Wander")
		return
	end
	STATES.Wander(self)
end

function EnemyBrain.Step(self: any, deltaTime: number)
	if self.State ~= "Rest" then
		local player, position = self:_findVisiblePlayer()
		if player then
			self.NoticedFor += deltaTime
			if self.State == "Chase" or self.NoticedFor >= self.Definition.TimeToNotice then
				self.Target, self.LastSeen, self.LastSeenAt = player, position, os.clock()
				if self.State ~= "Chase" then
					self:_setState("Chase")
				end
			end
		else
			self.NoticedFor = math.max(0, self.NoticedFor - deltaTime)
		end
	end
	STATES[self.State](self)
end

return EnemyBrain
