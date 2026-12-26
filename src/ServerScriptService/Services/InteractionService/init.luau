--!strict
-- Path:     ServerScriptService.Services.InteractionService (ModuleScript)
-- Purpose:  Puts a ProximityPrompt on every interactable object and checks each use on the server.
-- Depends:  InteractionConfig; the handler modules parented under this script; started by Main.
--
-- To add a kind of interactable, add a ModuleScript under this one and list it in HANDLER_NAMES.
-- A handler returns:
--   Tag                       CollectionService tag that marks its objects
--   GetPromptParent(object)   the part the prompt sits on
--   GetPromptText(object)     action text, object text
--   Setup(object)             optional, runs once per object
--   Interact(player, object)  runs only after every check here has passed

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local InteractionConfig = require(ReplicatedStorage.Shared.Config.InteractionConfig)

local HANDLER_NAMES = {
	"DoorInteraction",
	"PickupInteraction",
	"DocumentInteraction",
	"BreakerInteraction",
	"BadgeReaderInteraction",
}

local InteractionService = {}

type Binding = { Prompt: ProximityPrompt, Connections: { RBXScriptConnection } }

local handlers: { any } = {}
local bindings: { [Instance]: Binding } = {}
local readyAt: { [Instance]: number } = {}

-- The prompt runs on the player's device, so distance and line of sight are checked again here.
local function canInteract(player: Player, object: Instance, promptParent: BasePart): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character == nil or root == nil or humanoid == nil or humanoid.Health <= 0 then
		return false
	end
	if object:GetAttribute("IsAvailable") == false then
		return false
	end
	local head = character:FindFirstChild("Head") :: BasePart?
	local eye = if head then head.Position else root.Position
	local offset = promptParent.Position - eye
	if offset.Magnitude > InteractionConfig.MaxDistance + InteractionConfig.DistanceTolerance then
		return false
	end
	local ignored: { Instance } = { object }
	for _, other in game:GetService("Players"):GetPlayers() do
		if other.Character then
			table.insert(ignored, other.Character)
		end
	end
	-- Furniture never blocks a reach; walls and doors do. The builder tags the Furniture folder.
	for _, furniture in CollectionService:GetTagged("ReachThrough") do
		table.insert(ignored, furniture)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignored
	params.RespectCanCollide = true
	return workspace:Raycast(eye, offset, params) == nil
end

local function refreshPrompt(handler: any, object: Instance, prompt: ProximityPrompt)
	prompt.ActionText, prompt.ObjectText = handler.GetPromptText(object)
	prompt.Enabled = object:GetAttribute("IsAvailable") ~= false
end

local function bind(handler: any, object: Instance)
	if bindings[object] or not object:IsDescendantOf(workspace) then
		return
	end
	if handler.Setup then
		handler.Setup(object)
	end
	local promptParent = handler.GetPromptParent(object) :: BasePart

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "InteractPrompt"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.MaxActivationDistance = InteractionConfig.MaxDistance
	prompt.RequiresLineOfSight = false -- the object itself would block it; the server checks instead
	refreshPrompt(handler, object, prompt)
	prompt.Parent = promptParent

	local connections = {
		prompt.Triggered:Connect(function(player: Player)
			local now = os.clock()
			if now < (readyAt[object] or 0) or not canInteract(player, object, promptParent) then
				return
			end
			readyAt[object] = now + InteractionConfig.Cooldown
			handler.Interact(player, object)
		end),
		object.AttributeChanged:Connect(function()
			refreshPrompt(handler, object, prompt)
		end),
	}
	bindings[object] = { Prompt = prompt, Connections = connections }
end

local function unbind(object: Instance)
	local binding = bindings[object]
	if binding == nil then
		return
	end
	for _, connection in binding.Connections do
		connection:Disconnect()
	end
	binding.Prompt:Destroy()
	bindings[object] = nil
	readyAt[object] = nil
end

function InteractionService.Init()
	for _, name in HANDLER_NAMES do
		table.insert(handlers, (require :: any)(script:WaitForChild(name)))
	end
end

function InteractionService.Start()
	for _, handler in handlers do
		CollectionService:GetInstanceAddedSignal(handler.Tag):Connect(function(object)
			bind(handler, object)
		end)
		CollectionService:GetInstanceRemovedSignal(handler.Tag):Connect(unbind)
		for _, object in CollectionService:GetTagged(handler.Tag) do
			-- One badly built object must not stop the rest from working.
			local ok, message = pcall(bind, handler, object)
			if not ok then
				warn(`[InteractionService] {object:GetFullName()}: {message}`)
			end
		end
	end
end

return InteractionService
