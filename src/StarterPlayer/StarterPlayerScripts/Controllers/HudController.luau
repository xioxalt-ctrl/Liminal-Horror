--!strict
-- Path:     StarterPlayer.StarterPlayerScripts.Controllers.HudController (ModuleScript)
-- Purpose:  Sprint bar, battery bar, objective line, document reader, blackout and ending screens.
-- Depends:  PlayerMovement and PlayerFlashlight attributes, ReplicatedStorage.RunState attributes,
--           Remotes.DocumentOpened, Remotes.PlayerCaught. It builds its own ScreenGui.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local MovementConfig = require(ReplicatedStorage.Shared.Config.MovementConfig)
local FlashlightConfig = require(ReplicatedStorage.Shared.Config.FlashlightConfig)

local HudController = {}
local player = Players.LocalPlayer
local PAPER = Color3.fromRGB(236, 230, 205)

local function create(class: string, props: { [string]: any }, parent: Instance): any
	local instance = Instance.new(class :: any) :: any
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function label(props: { [string]: any }, parent: Instance): TextLabel
	local text = create("TextLabel", {
		BackgroundTransparency = 1, Font = Enum.Font.SpecialElite, TextColor3 = PAPER, TextSize = 20, TextWrapped = true,
	}, parent)
	for key, value in props do
		text[key] = value
	end
	return text
end

local function bar(name: string, position: UDim2, parent: Instance)
	local group = create("CanvasGroup", {
		Name = name, AnchorPoint = Vector2.new(0.5, 1), Position = position,
		Size = UDim2.fromOffset(260, 30), BackgroundTransparency = 1, GroupTransparency = 1,
	}, parent)
	local caption = label({ Size = UDim2.new(1, 0, 0, 18), TextSize = 14, Text = name }, group)
	local track = create("Frame", {
		Position = UDim2.new(0, 0, 1, -7), Size = UDim2.new(1, 0, 0, 5),
		BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4, BorderSizePixel = 0,
	}, group)
	local fill = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = PAPER, BorderSizePixel = 0 }, track)
	return { Group = group, Fill = fill, Caption = caption }
end

function HudController.Init() end

function HudController.Start()
	local gui = create("ScreenGui", { Name = "Hud", ResetOnSpawn = false, IgnoreGuiInset = true }, player:WaitForChild("PlayerGui"))
	local stamina = bar("Stamina", UDim2.new(0.5, 0, 1, -34), gui)
	local battery = bar("Flashlight", UDim2.new(0.5, 0, 1, -74), gui)
	local objective = label({ Position = UDim2.new(0, 24, 0, 60), Size = UDim2.fromOffset(420, 60), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, gui)
	local carried = label({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -28), Size = UDim2.fromOffset(300, 24), TextXAlignment = Enum.TextXAlignment.Right }, gui)

	local page = create("TextButton", {
		Name = "Document", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.75),
		BackgroundColor3 = Color3.fromRGB(226, 218, 190), BorderSizePixel = 0, AutoButtonColor = false, Text = "", Visible = false, Modal = true,
	}, gui)
	create("UISizeConstraint", { MaxSize = Vector2.new(460, 560) }, page)
	create("UIPadding", { PaddingLeft = UDim.new(0, 28), PaddingRight = UDim.new(0, 28), PaddingTop = UDim.new(0, 24), PaddingBottom = UDim.new(0, 18) }, page)
	local INK = Color3.fromRGB(40, 36, 28)
	local title = label({ Size = UDim2.new(1, 0, 0, 36), TextColor3 = INK, TextSize = 24 }, page)
	local body = label({ Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 1, -84), TextColor3 = INK, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, page)
	label({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 20), TextColor3 = INK, TextSize = 14, Text = "Click or walk away to put it down" }, page)

	local black = create("Frame", { Name = "Blackout", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 10 }, gui)
	local blackText = label({ Size = UDim2.fromScale(1, 1), TextSize = 30, TextTransparency = 1, ZIndex = 11 }, black)
	local function fade(alpha: number, text: string, duration: number)
		blackText.Text = text
		TweenService:Create(black, TweenInfo.new(duration), { BackgroundTransparency = alpha }):Play()
		TweenService:Create(blackText, TweenInfo.new(duration), { TextTransparency = alpha }):Play()
	end

	local runState = ReplicatedStorage:WaitForChild("RunState")
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local openedAt = Vector3.zero

	local function refreshObjective()
		objective.Text = (runState:GetAttribute("Objective") :: string?) or ""
	end
	runState:GetAttributeChangedSignal("Objective"):Connect(refreshObjective)
	refreshObjective()

	runState:GetAttributeChangedSignal("HasEnded"):Connect(function()
		if runState:GetAttribute("HasEnded") == true then
			fade(0, `3:07\n\nWelcome back, {runState:GetAttribute("EscapedBy")}.\nYour desk is ready.`, 1.5)
		else
			fade(1, "", 2)
		end
	end)

	remotes.PlayerCaught.OnClientEvent:Connect(function()
		page.Visible = false
		fade(0, "", 0.12)
		task.wait(3)
		if runState:GetAttribute("HasEnded") ~= true then
			fade(1, "", 2.5)
		end
	end)

	remotes.DocumentOpened.OnClientEvent:Connect(function(newTitle: string, newBody: string)
		title.Text, body.Text = newTitle, newBody
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		openedAt = if root then root.Position else Vector3.zero
		page.Visible = true
	end)
	page.Activated:Connect(function()
		page.Visible = false
	end)

	RunService.RenderStepped:Connect(function(deltaTime)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root == nil then
			return
		end
		if page.Visible and (root.Position - openedAt).Magnitude > 4 then
			page.Visible = false
		end
		local ease = 1 - math.exp(-8 * deltaTime)
		local staminaShare = ((root:GetAttribute("Stamina") :: number?) or MovementConfig.MaxStamina) / MovementConfig.MaxStamina
		stamina.Fill.Size = UDim2.fromScale(staminaShare, 1)
		stamina.Fill.BackgroundColor3 = if root:GetAttribute("IsExhausted") == true then Color3.fromRGB(190, 60, 45) else PAPER
		stamina.Group.GroupTransparency += ((if staminaShare < 0.995 then 0 else 1) - stamina.Group.GroupTransparency) * ease

		local batteryShare = ((root:GetAttribute("Battery") :: number?) or FlashlightConfig.MaxBattery) / FlashlightConfig.MaxBattery
		local showBattery = root:GetAttribute("IsFlashlightOn") == true or batteryShare < FlashlightConfig.LowBattery / 100
		battery.Fill.Size = UDim2.fromScale(batteryShare, 1)
		battery.Group.GroupTransparency += ((if showBattery then 0 else 1) - battery.Group.GroupTransparency) * ease

		local badge = player:GetAttribute("CarriedBadge")
		carried.Text = if badge then `Badge: {badge}` else ""
	end)
end

return HudController
