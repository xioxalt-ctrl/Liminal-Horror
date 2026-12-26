--!strict
-- Path:     ReplicatedStorage.Simulation.PlayerMovement (ModuleScript)
-- Purpose:  Walk, sprint, stamina and crouch. Runs on the client (predicted) and the server (final say).
-- Depends:  ReplicatedStorage.Shared.Config.MovementConfig; called by ReplicatedStorage.Simulation.
--
-- State lives in attributes on the HumanoidRootPart, because attributes roll back and Luau variables do not:
--   Stamina (number), StaminaRegenAt (number, time()), IsExhausted, IsSprinting, IsCrouching (booleans),
--   StandingHipHeight (number)
-- Other systems may READ these. Only this module writes them.
-- Inside SimulatePlayer: no waiting, no math.random, no os.clock, no RemoteEvents, no sounds.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MovementConfig = require(ReplicatedStorage.Shared.Config.MovementConfig)

local PlayerMovement = {}

PlayerMovement.Actions = {
	{
		Name = "SprintAction",
		Type = Enum.InputActionType.Bool,
		Keys = { Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3 },
	},
	{
		Name = "CrouchAction",
		Type = Enum.InputActionType.Bool,
		Keys = { Enum.KeyCode.C, Enum.KeyCode.LeftControl, Enum.KeyCode.ButtonB },
	},
}

local function isHeld(context: Instance, actionName: string): boolean
	local action = context:FindFirstChild(actionName) :: InputAction?
	return action ~= nil and action:GetState() == true
end

-- True when something solid is where the standing player's head would be.
local function isStandingBlocked(character: Model, root: BasePart, riseNeeded: number): boolean
	local head = character:FindFirstChild("Head") :: BasePart?
	if head == nil then
		return false
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	-- Start at the root so the cast can never begin inside a low ceiling.
	local headTop = (head.Position.Y - root.Position.Y) + head.Size.Y / 2
	local radius = 0.5
	local distance = headTop + riseNeeded + MovementConfig.StandClearance - radius
	return workspace:Spherecast(root.Position, radius, Vector3.yAxis * distance, params) ~= nil
end

function PlayerMovement.SimulatePlayer(
	_player: Player,
	humanoid: Humanoid,
	root: BasePart,
	context: Instance,
	deltaTime: number
)
	if humanoid.Health <= 0 then
		return
	end
	local character = root.Parent :: Model
	local now = time()

	-- Read
	local stamina = (root:GetAttribute("Stamina") :: number?) or MovementConfig.MaxStamina
	local regenAt = (root:GetAttribute("StaminaRegenAt") :: number?) or 0
	local isExhausted = root:GetAttribute("IsExhausted") == true
	local wasCrouching = root:GetAttribute("IsCrouching") == true
	local standingHipHeight = root:GetAttribute("StandingHipHeight") :: number?
	if standingHipHeight == nil or not wasCrouching then
		-- Re-read while standing: avatar scaling can change it just after spawn.
		standingHipHeight = humanoid.HipHeight
	end
	assert(standingHipHeight ~= nil)

	-- Crouch
	local crouchHipHeight = math.min(
		standingHipHeight,
		math.max(MovementConfig.MinHipHeight, standingHipHeight - MovementConfig.CrouchDrop)
	)
	local isCrouching = isHeld(context, "CrouchAction")
	if wasCrouching and not isCrouching then
		isCrouching = isStandingBlocked(character, root, standingHipHeight - crouchHipHeight)
	end

	-- Sprint and stamina
	local isMoving = humanoid.MoveDirection.Magnitude > 0.1
	local isSprinting = isHeld(context, "SprintAction") and isMoving and not isCrouching and not isExhausted
	if isSprinting then
		stamina = math.max(0, stamina - MovementConfig.StaminaDrainPerSecond * deltaTime)
		regenAt = now + MovementConfig.StaminaRegenDelay
		if stamina <= 0 then
			isExhausted = true
		end
	elseif now >= regenAt then
		stamina = math.min(MovementConfig.MaxStamina, stamina + MovementConfig.StaminaRegenPerSecond * deltaTime)
		if stamina >= MovementConfig.StaminaRecoverThreshold then
			isExhausted = false
		end
	end

	-- Write
	humanoid.HipHeight = if isCrouching then crouchHipHeight else standingHipHeight
	humanoid.WalkSpeed = if isCrouching
		then MovementConfig.CrouchSpeed
		elseif isSprinting then MovementConfig.SprintSpeed
		else MovementConfig.WalkSpeed
	root:SetAttribute("Stamina", stamina)
	root:SetAttribute("StaminaRegenAt", regenAt)
	root:SetAttribute("IsExhausted", isExhausted)
	root:SetAttribute("IsSprinting", isSprinting)
	root:SetAttribute("IsCrouching", isCrouching)
	root:SetAttribute("StandingHipHeight", standingHipHeight)
end

return PlayerMovement
