--!strict
-- Auswahl von 2 Zutaten im Rucksack und der grosse MIXEN-Knopf.
-- Der Knopf ist nur aktiv, wenn man beim Mixer steht. Sonst zeigt ein Pfeil den Weg.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)

local ClientState = require(script.Parent.Parent.ClientState)
local Effects = require(script.Parent.Effects)
local Hud = require(script.Parent.Parent.UI.Hud)
local Theme = require(script.Parent.Parent.UI.Theme)
local Toasts = require(script.Parent.Parent.UI.Toasts)
local Ui = require(script.Parent.Parent.UI.Ui)

local MixerController = {}

local selection: { string } = {}
local button: TextButton
local buttonScale: UIScale
local hint: TextLabel
local arrow: Part
local busyUntil = 0

local function isNearMixerImpl(): boolean
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	local dx = root.Position.X - Config.Mixer.X
	local dz = root.Position.Z - Config.Mixer.Z
	-- etwas kleiner als beim Server, damit der Server nie "zu weit" sagt
	return math.sqrt(dx * dx + dz * dz) <= Config.Mixer.MaxDistance - 2
end

local function owned(id: string): number
	local ingredients = ClientState.data.ingredients or {}
	return ingredients[id] or 0
end

-- Auswahl bereinigen, wenn Zutaten weg sind
local function sanitize()
	local kept = {}
	for _, id in selection do
		if owned(id) > 0 and not table.find(kept, id) then
			table.insert(kept, id)
		end
	end
	selection = kept
	Hud.setSelected(selection)
end

local function toggle(id: string)
	local index = table.find(selection, id)
	if index then
		table.remove(selection, index)
	else
		if #selection >= 2 then
			table.remove(selection, 1)
		end
		table.insert(selection, id)
	end
	Hud.setSelected(selection)
	Effects.sound("Plop", 0.4, 1.3)
end

local function updateButton()
	local now = os.clock()
	local near = isNearMixerImpl()
	local ready = #selection == 2 and near and now >= busyUntil
	button.Visible = #selection > 0 or now < busyUntil
	if now < busyUntil then
		button.Text = ClientState.text("mixer.mixing")
		button.BackgroundColor3 = Color3.fromRGB(150, 150, 170)
	elseif #selection == 2 and not near then
		button.Text = ClientState.text("mixer.goTo")
		button.BackgroundColor3 = Theme.Colors.Sky
	elseif #selection == 1 then
		button.Text = ClientState.text("mixer.pick1")
		button.BackgroundColor3 = Color3.fromRGB(150, 150, 170)
	else
		button.Text = ClientState.text("mixer.mix")
		button.BackgroundColor3 = Theme.Colors.Accent
	end
	button.Active = ready
	-- Pfeil ueber dem Mixer, solange man 2 Zutaten hat, aber zu weit weg ist
	arrow.Transparency = if #selection == 2 and not near then 0 else 1
	hint.Visible = #selection == 0
		and now >= busyUntil
		and ClientState.data.tutorialDone == true
		and MixerController.hasTwoDifferent()
	hint.Text = ClientState.text("mixer.pick2")
end

function MixerController.selectionCount(): number
	return #selection
end

function MixerController.isNearMixer(): boolean
	return isNearMixerImpl()
end

function MixerController.buttonPosition(): GuiObject
	return button
end

function MixerController.hasTwoDifferent(): boolean
	local kinds = 0
	for _, count in ClientState.data.ingredients or {} do
		if count > 0 then
			kinds += 1
		end
	end
	return kinds >= 2
end

local function onPress()
	if os.clock() < busyUntil then
		return
	end
	if #selection < 2 then
		return
	end
	if not isNearMixerImpl() then
		Toasts.show(ClientState.text("error.mixerFar"), "error")
		return
	end
	Net.get("Mix"):FireServer(selection[1], selection[2])
	busyUntil = os.clock() + 1 -- wird bei Erfolg durch MixResult verlaengert
	buttonScale.Scale = 0.8
	TweenService:Create(buttonScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

-- Wird von der Enthuellung aufgerufen, wenn das Mixen geklappt hat
function MixerController.onMixStarted()
	selection = {}
	Hud.setSelected(selection)
	busyUntil = os.clock() + Config.Mixer.Cooldown
end

function MixerController.init(gui: ScreenGui)
	button = Ui.new("TextButton", {
		Name = "MixButton",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.fromOffset(230, 74),
		BackgroundColor3 = Theme.Colors.Accent,
		Font = Theme.Font,
		TextScaled = true,
		TextColor3 = Theme.Colors.Text,
		Text = "",
		Visible = false,
		Parent = gui,
	}, {
		Ui.corner(22),
		Ui.stroke(5),
		Ui.new("UIPadding", {
			PaddingTop = UDim.new(0, 10),
			PaddingBottom = UDim.new(0, 10),
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 12),
		}),
	})
	Ui.new("UIStroke", {
		Thickness = 3,
		Color = Theme.Colors.Outline,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		Parent = button,
	})
	buttonScale = Ui.new("UIScale", { Parent = button })
	button.Activated:Connect(onPress)

	hint = Ui.label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -30),
		Size = UDim2.fromOffset(300, 40),
		Visible = false,
		Parent = gui,
	})

	-- Hüpfender Pfeil ueber dem Mixer (nur lokal sichtbar)
	arrow = Instance.new("Part")
	arrow.Name = "MixerArrow"
	arrow.Shape = Enum.PartType.Block
	arrow.Size = Vector3.new(3, 3, 3)
	arrow.Color = Theme.Colors.Coin
	arrow.Material = Enum.Material.Neon
	arrow.Anchored = true
	arrow.CanCollide = false
	arrow.CanQuery = false
	arrow.CanTouch = false
	arrow.Transparency = 1
	arrow.Parent = Workspace
	local tip = Instance.new("WedgePart")
	tip.Size = Vector3.new(1, 3, 3)
	tip.Color = Theme.Colors.Coin
	tip.Material = Enum.Material.Neon
	tip.Anchored = true
	tip.CanCollide = false
	tip.CanQuery = false
	tip.CanTouch = false
	tip.Parent = arrow

	Hud.ChipPressed = toggle
	ClientState.Changed:Connect(function(key)
		if key == "ingredients" then
			sanitize()
		end
	end)

	RunService.Heartbeat:Connect(function()
		updateButton()
		if arrow.Transparency < 1 then
			local t = os.clock()
			local y = Config.Map.GroundY + 28 + math.sin(t * 4) * 1.5
			arrow.CFrame = CFrame.new(Config.Mixer.X, y, Config.Mixer.Z) * CFrame.Angles(0, t * 2, 0)
			-- Spitze zeigt nach unten
			tip.CFrame = arrow.CFrame * CFrame.new(0, -3, 0) * CFrame.Angles(0, 0, math.rad(180))
			tip.Transparency = 0
		else
			tip.Transparency = 1
		end
	end)
end

return MixerController
