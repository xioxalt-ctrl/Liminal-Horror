--!strict
-- Path:     StarterPlayer.StarterPlayerScripts.Controllers.DoorController (ModuleScript)
-- Purpose:  Swings each door's visible Leaf to match its IsOpen attribute. Cosmetic only.
-- Depends:  InteractionConfig; doors built as described in DoorInteraction.
-- Audio:    door open, close and locked-rattle sounds belong in setOpen() (roadmap step 4).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local InteractionConfig = require(ReplicatedStorage.Shared.Config.InteractionConfig)

local DoorController = {}

local SWING = TweenInfo.new(InteractionConfig.DoorSwingTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local cleanups: { [Instance]: () -> () } = {}

local function watch(door: Instance)
	if cleanups[door] then
		return
	end
	local blocker = door:WaitForChild("Blocker", 10) :: BasePart?
	local leaf = door:WaitForChild("Leaf", 10) :: BasePart?
	if blocker == nil or leaf == nil or cleanups[door] then
		return
	end

	local angle = Instance.new("NumberValue") -- degrees, tweened so the leaf turns around its hinge
	local tween: Tween? = nil

	local function draw()
		local hinge = CFrame.new(-blocker.Size.X / 2, 0, 0)
		leaf.CFrame = blocker.CFrame * hinge * CFrame.Angles(0, math.rad(angle.Value), 0) * hinge:Inverse()
	end
	local function getTarget(): number
		if door:GetAttribute("IsOpen") ~= true then
			return 0
		end
		return InteractionConfig.DoorOpenAngle * ((door:GetAttribute("SwingDirection") :: number?) or 1)
	end
	local function setOpen()
		if tween then
			tween:Cancel()
		end
		tween = TweenService:Create(angle, SWING, { Value = getTarget() })
		tween:Play()
	end

	-- A door that was already open when it loaded should not swing.
	angle.Value = getTarget()
	draw()
	local changed = angle.Changed:Connect(draw)
	local opened = door:GetAttributeChangedSignal("IsOpen"):Connect(setOpen)
	cleanups[door] = function()
		changed:Disconnect()
		opened:Disconnect()
		angle:Destroy()
	end
end

local function unwatch(door: Instance)
	local cleanup = cleanups[door]
	if cleanup then
		cleanups[door] = nil
		cleanup()
	end
end

function DoorController.Init() end

function DoorController.Start()
	CollectionService:GetInstanceAddedSignal("Door"):Connect(watch)
	CollectionService:GetInstanceRemovedSignal("Door"):Connect(unwatch)
	for _, door in CollectionService:GetTagged("Door") do
		task.spawn(watch, door)
	end
end

return DoorController
