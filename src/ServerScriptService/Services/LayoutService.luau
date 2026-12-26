--!strict
-- Path:     ServerScriptService.Services.LayoutService (ModuleScript)
-- Purpose:  Swaps pieces of the map while no player can see them or stand in them.
-- Depends:  Models with ModuleId and Variant attributes in Map.Office.Modules and ServerStorage.MapModules; Server Authority (Player:GetCameraState)

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local SAFE_DISTANCE = 14 -- nobody may be this close to the piece
local VIEW_MARGIN = 12 -- degrees added to the camera's view, to allow for lag and quick turns
local CHECK_INTERVAL = 0.5

local LayoutService = {}
local wanted: { [string]: string } = {}

local function find(parent: Instance, moduleId: string, variant: string?): Model?
	for _, model in parent:GetChildren() do
		if model:GetAttribute("ModuleId") == moduleId and (variant == nil or model:GetAttribute("Variant") == variant) then
			return model :: Model
		end
	end
	return nil
end

-- Checks a grid of points through the piece against one player's camera.
local function canSee(player: Player, boxCFrame: CFrame, boxSize: Vector3, model: Model): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root == nil then
		return false
	end
	local localPosition = boxCFrame:PointToObjectSpace(root.Position)
	local outside = Vector3.new(
		math.max(0, math.abs(localPosition.X) - boxSize.X / 2),
		0,
		math.max(0, math.abs(localPosition.Z) - boxSize.Z / 2)
	)
	if outside.Magnitude < SAFE_DISTANCE then
		return true
	end
	local camera = player:GetCameraState()
	local aspect = camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y)
	local halfHeight = math.rad(camera.FieldOfView / 2)
	local halfView = math.atan(math.tan(halfHeight) * math.sqrt(1 + aspect * aspect)) + math.rad(VIEW_MARGIN)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character :: Model, model }
	params.RespectCanCollide = true
	for x = -0.5, 0.5, 0.125 do
		for z = -0.5, 0.5, 0.25 do
			for y = -0.3, 0.3, 0.3 do
				local point = boxCFrame:PointToWorldSpace(Vector3.new(x * boxSize.X, y * boxSize.Y, z * boxSize.Z))
				local offset = point - camera.CFrame.Position
				if camera.CFrame.LookVector:Angle(offset) < halfView then
					local hit = workspace:Raycast(camera.CFrame.Position, offset, params)
					-- Glass is solid but see-through, so it does not count as cover.
					if hit == nil or hit.Instance.Transparency > 0.1 then
						return true
					end
				end
			end
		end
	end
	return false
end

function LayoutService.SwapNow(moduleId: string, variant: string)
	wanted[moduleId] = nil
	local current = find(workspace.Map.Office.Modules, moduleId)
	if current and current:GetAttribute("Variant") == variant then
		return
	end
	local replacement = find(ServerStorage.MapModules, moduleId, variant)
	assert(replacement, `No variant {variant} of {moduleId} in ServerStorage.MapModules`)
	replacement.Parent = workspace.Map.Office.Modules
	if current then
		current.Parent = ServerStorage.MapModules
	end
end

function LayoutService.SwapWhenUnseen(moduleId: string, variant: string)
	wanted[moduleId] = variant
end

function LayoutService.Init() end

function LayoutService.Start()
	task.spawn(function()
		while true do
			task.wait(CHECK_INTERVAL)
			for moduleId, variant in table.clone(wanted) do
				local current = find(workspace.Map.Office.Modules, moduleId)
				if current == nil then
					continue
				end
				local boxCFrame, boxSize = current:GetBoundingBox()
				local isSeen = false
				for _, player in Players:GetPlayers() do
					if canSee(player, boxCFrame, boxSize, current) then
						isSeen = true
						break
					end
				end
				if not isSeen then
					LayoutService.SwapNow(moduleId, variant)
				end
			end
		end
	end)
end

return LayoutService
