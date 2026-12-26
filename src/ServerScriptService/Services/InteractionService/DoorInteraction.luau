--!strict
-- Path:     ServerScriptService.Services.InteractionService.DoorInteraction (ModuleScript)
-- Purpose:  Opens and closes doors. The server owns whether a doorway is solid.
-- Depends:  InteractionService; DoorController on the client draws the swing.
--
-- A door is a Model tagged "Door", ModelStreamingMode = Atomic, containing:
--   Blocker  invisible anchored Part filling the doorway; solid only while the door is closed
--   Leaf     visible anchored Part, not solid; the hinge is on the Blocker's left (-X) edge
-- Attributes on the Model:
--   IsOpen (boolean), IsLocked (boolean), SwingDirection (1 or -1, set here)

local Players = game:GetService("Players")

local DoorInteraction = { Tag = "Door" }

local function getBlocker(door: Instance): BasePart
	local blocker = door:FindFirstChild("Blocker")
	assert(blocker and blocker:IsA("BasePart"), "a Door needs a Part named Blocker")
	return blocker
end

local function applySolid(door: Instance)
	local blocker = getBlocker(door)
	local isClosed = door:GetAttribute("IsOpen") ~= true
	blocker.CanCollide = isClosed
	blocker.CanQuery = isClosed -- a closed door also blocks sight checks
end

local function isDoorwayOccupied(blocker: BasePart): boolean
	local characters: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(characters, player.Character)
		end
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = characters
	local size = blocker.Size + Vector3.new(0, 0, 1)
	return #workspace:GetPartBoundsInBox(blocker.CFrame, size, params) > 0
end

-- For server systems that move doors themselves: the enemy, the exit and the run reset.
function DoorInteraction.SetOpen(door: Instance, isOpen: boolean, fromPosition: Vector3?)
	if fromPosition then
		local side = getBlocker(door).CFrame:PointToObjectSpace(fromPosition).Z
		door:SetAttribute("SwingDirection", if side >= 0 then 1 else -1)
	end
	door:SetAttribute("IsOpen", isOpen)
	applySolid(door)
end

function DoorInteraction.GetPromptParent(door: Instance): BasePart
	return getBlocker(door)
end

function DoorInteraction.GetPromptText(door: Instance): (string, string)
	if door:GetAttribute("IsLocked") == true then
		return "Locked", "Door"
	end
	return if door:GetAttribute("IsOpen") == true then "Close" else "Open", "Door"
end

function DoorInteraction.Setup(door: Instance)
	applySolid(door)
end

function DoorInteraction.Interact(player: Player, door: Instance)
	if door:GetAttribute("IsLocked") == true then
		return
	end
	local blocker = getBlocker(door)
	if door:GetAttribute("IsOpen") == true then
		-- Never close a solid door on top of someone.
		if isDoorwayOccupied(blocker) then
			return
		end
		door:SetAttribute("IsOpen", false)
	else
		-- Swing away from whoever opened it.
		local root = (player.Character :: Model):FindFirstChild("HumanoidRootPart") :: BasePart
		local side = blocker.CFrame:PointToObjectSpace(root.Position).Z
		door:SetAttribute("SwingDirection", if side >= 0 then 1 else -1)
		door:SetAttribute("IsOpen", true)
	end
	applySolid(door)
end

return DoorInteraction
