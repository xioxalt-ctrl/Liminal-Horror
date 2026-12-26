--!strict
-- Path:     ServerScriptService.Services.RunFlowService (ModuleScript)
-- Purpose:  The objective chain, being caught, the ending and the reset.
-- Depends:  LayoutService, DoorInteraction, RunState folder, Remotes.PlayerCaught, tags RecoverySpawn, Pickup, LightBank, Door, BadgeReader

-- RunState attributes (read by clients and other services):
--   Objective (string), IsPowerOn, IsBadgeTaken, HasEnded (booleans), EscapedBy (string)

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LayoutService = require(script.Parent.LayoutService)

local CORRECT_BADGE = "M. Vale" -- the name on the seating plan that is missing from the staff list
local LIGHTS_LOST_WITH_POWER = { "NorthCorridor_Light_05", "WestCorridor_Light_01", "CubicleHall_Light_02", "CubicleHall_Light_07" }
local CAUGHT_BLACKOUT = 2
local CAUGHT_IMMUNITY = 14
local ENDING_DELAY = 5
local RESET_DELAY = 12

local RunFlowService = {}

local runState = ReplicatedStorage:WaitForChild("RunState")
local playerCaught = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PlayerCaught") :: RemoteEvent
local startLights: { [Instance]: boolean } = {}
local startPlaces: { [BasePart]: CFrame } = {}
local carriedBadge: { [Player]: BasePart } = {}
local safeUntil: { [Player]: number } = {}

local function setReaderMessage(message: string)
	for _, reader in CollectionService:GetTagged("BadgeReader") do
		reader:SetAttribute("Message", message)
	end
end

function RunFlowService.SetPickupAvailable(pickup: BasePart, isAvailable: boolean)
	pickup:SetAttribute("IsAvailable", isAvailable)
	pickup.Transparency = if isAvailable then 0 else 1
end

local function dropBadge(player: Player, place: CFrame?)
	local badge = carriedBadge[player]
	if badge == nil then
		return
	end
	carriedBadge[player] = nil
	player:SetAttribute("CarriedBadge", nil)
	badge.CFrame = place or startPlaces[badge]
	RunFlowService.SetPickupAvailable(badge, true)
end

function RunFlowService.TakeBadge(player: Player, badge: BasePart)
	dropBadge(player, nil)
	carriedBadge[player] = badge
	player:SetAttribute("CarriedBadge", badge:GetAttribute("OwnerName"))
	RunFlowService.SetPickupAvailable(badge, false)
	if badge:GetAttribute("OwnerName") == CORRECT_BADGE and runState:GetAttribute("IsBadgeTaken") ~= true then
		runState:SetAttribute("IsBadgeTaken", true)
		LayoutService.SwapWhenUnseen("SouthCorridorMiddle", "Long")
	end
end

function RunFlowService.RestorePower()
	if runState:GetAttribute("IsPowerOn") == true then
		return
	end
	runState:SetAttribute("IsPowerOn", true)
	runState:SetAttribute("Objective", "Find the working badge. Use it at the stairwell.")
	setReaderMessage("Reader: ready")
	for _, bank in CollectionService:GetTagged("LightBank") do
		bank:SetAttribute("IsPowered", table.find(LIGHTS_LOST_WITH_POWER, bank.Name) == nil)
	end
	for _, breaker in CollectionService:GetTagged("Breaker") do
		breaker:SetAttribute("IsAvailable", false)
	end
	LayoutService.SwapWhenUnseen("HiddenRoomWall", "Door")
end

local function setDoorOpen(door: Instance, isOpen: boolean)
	-- Required here, not at the top: InteractionService loads after this module.
	local DoorInteraction = (require :: any)(script.Parent.InteractionService.DoorInteraction)
	DoorInteraction.SetOpen(door, isOpen)
end

local function getExitDoor(): Instance
	return workspace.Map.Office.Doors:WaitForChild("Stairwell_ExitDoor")
end

function RunFlowService.UseBadge(player: Player, reader: Instance)
	if runState:GetAttribute("HasEnded") == true or getExitDoor():GetAttribute("IsOpen") == true then
		return
	end
	if runState:GetAttribute("IsPowerOn") ~= true then
		return
	end
	local badge = carriedBadge[player]
	if badge == nil then
		reader:SetAttribute("Message", "Reader: no badge")
		return
	end
	if badge:GetAttribute("OwnerName") ~= CORRECT_BADGE then
		reader:SetAttribute("Message", "Reader: not recognised")
		return
	end
	reader:SetAttribute("Message", "Reader: goodnight")
	runState:SetAttribute("Objective", "Leave.")
	local exitDoor = getExitDoor()
	exitDoor:SetAttribute("IsLocked", false)
	setDoorOpen(exitDoor, true)
	task.wait(ENDING_DELAY)
	runState:SetAttribute("EscapedBy", player.DisplayName)
	runState:SetAttribute("HasEnded", true)
	task.wait(RESET_DELAY)
	RunFlowService.Reset()
end

local function moveToRecovery(player: Player)
	local character = player.Character
	local spawns = CollectionService:GetTagged("RecoverySpawn")
	if character and #spawns > 0 then
		local index = (player.UserId % #spawns) + 1
		character:PivotTo(CFrame.new((spawns[index] :: BasePart).Position + Vector3.new(0, 2.5, 0)))
	end
end

function RunFlowService.IsSafe(player: Player): boolean
	return runState:GetAttribute("HasEnded") == true or os.clock() < (safeUntil[player] or 0)
end

function RunFlowService.CatchPlayer(player: Player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root == nil or RunFlowService.IsSafe(player) then
		return
	end
	safeUntil[player] = os.clock() + CAUGHT_IMMUNITY
	playerCaught:FireClient(player)
	dropBadge(player, CFrame.new(root.Position.X, 0.15, root.Position.Z))
	root:SetAttribute("Battery", ((root:GetAttribute("Battery") :: number?) or 100) / 2)
	task.delay(CAUGHT_BLACKOUT, moveToRecovery, player)
end

function RunFlowService.Reset()
	for _, player in Players:GetPlayers() do
		dropBadge(player, nil)
		safeUntil[player] = os.clock() + CAUGHT_IMMUNITY
		task.spawn(player.LoadCharacterAsync, player)
	end
	for badge, place in startPlaces do
		badge.CFrame = place
		RunFlowService.SetPickupAvailable(badge, true)
	end
	for _, breaker in CollectionService:GetTagged("Breaker") do
		breaker:SetAttribute("IsAvailable", true)
	end
	LayoutService.SwapNow("SouthCorridorMiddle", "Short")
	LayoutService.SwapNow("HiddenRoomWall", "Sealed")
	for _, door in CollectionService:GetTagged("Door") do
		if door:IsDescendantOf(workspace) then
			setDoorOpen(door, false)
		end
	end
	getExitDoor():SetAttribute("IsLocked", true)
	for bank, isPowered in startLights do
		bank:SetAttribute("IsPowered", isPowered)
	end
	setReaderMessage("Reader: no power")
	runState:SetAttribute("IsPowerOn", false)
	runState:SetAttribute("IsBadgeTaken", false)
	runState:SetAttribute("EscapedBy", "")
	runState:SetAttribute("Objective", "The stairwell is locked. Restore the power.")
	runState:SetAttribute("HasEnded", false)
end

function RunFlowService.Init()
	for _, bank in CollectionService:GetTagged("LightBank") do
		startLights[bank] = bank:GetAttribute("IsPowered") == true
	end
	for _, pickup in CollectionService:GetTagged("Pickup") do
		startPlaces[pickup :: BasePart] = (pickup :: BasePart).CFrame
	end
end

function RunFlowService.Start()
	setReaderMessage("Reader: no power")
	runState:SetAttribute("IsPowerOn", false)
	runState:SetAttribute("IsBadgeTaken", false)
	runState:SetAttribute("HasEnded", false)
	runState:SetAttribute("Objective", "The stairwell is locked. Restore the power.")
	Players.PlayerRemoving:Connect(function(player)
		dropBadge(player, nil)
		safeUntil[player] = nil
	end)
end

return RunFlowService
