--!strict
-- Path:     StarterPlayer.StarterPlayerScripts.Controllers.CameraController (ModuleScript)
-- Purpose:  First-person feel: step bob and a slight field-of-view change when sprinting. Cosmetic only.
-- Depends:  MovementConfig; the attributes PlayerMovement writes; StarterPlayer.CameraMode = LockFirstPerson,
--           which keeps Roblox's own camera in first person. This module only adds to it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MovementConfig = require(ReplicatedStorage.Shared.Config.MovementConfig)

local CameraController = {}

local player = Players.LocalPlayer
local bobPhase = 0
local bobHeight = 0

-- Same smoothing at any frame rate.
local function approach(current: number, target: number, response: number, deltaTime: number): number
	return current + (target - current) * (1 - math.exp(-response * deltaTime))
end

local function update(deltaTime: number)
	local camera = workspace.CurrentCamera
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if camera == nil or root == nil then
		return
	end

	local isSprinting = root:GetAttribute("IsSprinting") == true
	local isCrouching = root:GetAttribute("IsCrouching") == true
	local velocity = root.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude

	local targetHeight = 0
	if speed > 1 then
		targetHeight = if isSprinting
			then MovementConfig.SprintBobHeight
			elseif isCrouching then MovementConfig.CrouchBobHeight
			else MovementConfig.WalkBobHeight
		bobPhase = (bobPhase + speed * deltaTime / MovementConfig.BobStrideLength) % 2
	end
	bobHeight = approach(bobHeight, targetHeight, MovementConfig.BobResponse, deltaTime)

	-- One dip per step, and one sideways sway per two steps. Position only: adding rotation
	-- here would feed back into Roblox's camera and make the view drift.
	local vertical = math.sin(bobPhase * 2 * math.pi) * bobHeight
	local sideways = math.sin(bobPhase * math.pi) * bobHeight * 0.5
	camera.CFrame += Vector3.yAxis * vertical + camera.CFrame.RightVector * sideways

	local targetFieldOfView = if isSprinting
		then MovementConfig.SprintFieldOfView
		else MovementConfig.BaseFieldOfView
	camera.FieldOfView = approach(camera.FieldOfView, targetFieldOfView, MovementConfig.FieldOfViewResponse, deltaTime)
end

function CameraController.Init() end

function CameraController.Start()
	RunService:BindToRenderStep("CameraController", Enum.RenderPriority.Camera.Value + 1, update)
end

return CameraController
