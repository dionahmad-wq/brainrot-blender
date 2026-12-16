--!strict
-- Klauen aus Sicht des Spielers:
--  * Besitzer: roter Alarm + grosser QUIETSCH!-Knopf (Quietsche-Gurke)
--  * Dieb: Hinweis + leuchtender Pfeil ueber der eigenen Basis
--  * Alle: Gurken-Bonk-Effekt, Schild-Kuppel, Neulings-Schutz-Anzeige, SCHILD-Knopf
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Format)
local IngredientArt = require(Shared.IngredientArt)
local Net = require(Shared.Net)

local ClientState = require(script.Parent.Parent.ClientState)
local Effects = require(script.Parent.Effects)
local Theme = require(script.Parent.Parent.UI.Theme)
local Toasts = require(script.Parent.Parent.UI.Toasts)
local Ui = require(script.Parent.Parent.UI.Ui)

local StealController = {}

local alarm: TextLabel
local squeakButton: TextButton
local shieldButton: TextButton
local protectedLabel: TextLabel
local homeArrow: Part
local ownerAlarmActive = false
local carrying = false

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function myBase(): Model?
	local index = ClientState.baseIndex
	local bases = Workspace:FindFirstChild("Bases")
	return if index and bases then bases:FindFirstChild("Base" .. index) :: Model? else nil
end

local function onState(info: any)
	if type(info) ~= "table" or type(info.state) ~= "string" then
		return
	end
	local vars = { name = tostring(info.name or "?"), other = tostring(info.other or "?") }
	if info.role == "owner" then
		if info.state == "start" then
			ownerAlarmActive = true
			alarm.Text = ClientState.text("steal.ownerStart", vars)
			alarm.Visible = true
			squeakButton.Visible = true
			Effects.sound("Alarm", 0.8)
			Effects.shake(0.5, 0.4)
		else
			ownerAlarmActive = false
			alarm.Visible = false
			squeakButton.Visible = false
			if info.state == "done" then
				Toasts.show(ClientState.text("steal.ownerDone", vars), "error")
			elseif info.state == "squeaked" then
				Toasts.show(ClientState.text("steal.ownerSaved", vars), "good")
			else
				Toasts.show(ClientState.text("steal.failed", vars))
			end
		end
	elseif info.role == "thief" then
		if info.state == "start" then
			carrying = true
			Toasts.show(ClientState.text("steal.thiefStart"), "good")
		else
			carrying = false
			if info.state == "done" then
				Toasts.show(ClientState.text("steal.thiefDone", vars), "good")
				Effects.sound("Coin", 0.8)
				Effects.shake(0.6, 0.3)
			elseif info.state == "squeaked" then
				Toasts.show(ClientState.text("steal.thiefSqueaked"), "error")
			else
				Toasts.show(ClientState.text("steal.failed", vars))
			end
		end
	end
end

-- Die Quietsche-Gurke bonkt den Dieb (fuer alle sichtbar)
local function onSqueakFx(thiefUserId: any)
	if type(thiefUserId) ~= "number" then
		return
	end
	local thief = Players:GetPlayerByUserId(thiefUserId)
	local character = thief and thief.Character
	local head = character and character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end
	local pickle = IngredientArt.build("pickle", 2.2)
	pickle.Parent = Workspace
	local value = Instance.new("NumberValue")
	value.Value = 0
	value.Changed:Connect(function(angle)
		if head.Parent then
			pickle:PivotTo(head.CFrame * CFrame.new(0, 3.5, 2) * CFrame.Angles(math.rad(-angle), 0, 0))
		end
	end)
	value.Value = 1
	local swing = TweenService:Create(value, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { Value = 100 })
	swing:Play()
	swing.Completed:Once(function()
		Effects.poof(head.Position + Vector3.new(0, 1.5, 0), Color3.fromRGB(96, 178, 64), 10)
		Effects.sound("Squeak", 1)
		local billboard = Ui.new("BillboardGui", {
			Size = UDim2.fromScale(6, 2),
			StudsOffset = Vector3.new(0, 3, 0),
			AlwaysOnTop = true,
			LightInfluence = 0,
			Parent = head,
		})
		Ui.label({
			Text = ClientState.text("steal.squeak"),
			TextColor3 = Color3.fromRGB(120, 255, 120),
			Size = UDim2.fromScale(1, 1),
			Parent = billboard,
		})
		task.delay(1.2, function()
			billboard:Destroy()
			pickle:Destroy()
			value:Destroy()
		end)
	end)
end

local function updateHud()
	local base = myBase()
	local t = now()
	-- Schild-Knopf
	local shieldUntil = base and base:GetAttribute("ShieldUntil")
	local readyAt = base and base:GetAttribute("ShieldReadyAt")
	if type(shieldUntil) == "number" and shieldUntil > t then
		shieldButton.Text = "🛡 " .. Format.time(shieldUntil - t)
		shieldButton.BackgroundColor3 = Theme.Colors.Sky
	elseif type(readyAt) == "number" and readyAt > t then
		shieldButton.Text = "🛡 " .. Format.time(readyAt - t)
		shieldButton.BackgroundColor3 = Color3.fromRGB(140, 140, 160)
	else
		shieldButton.Text = "🛡 " .. ClientState.text("hud.shield")
		shieldButton.BackgroundColor3 = Theme.Colors.Good
	end
	-- Neulings-Schutz
	local protectedUntil = Players.LocalPlayer:GetAttribute("ProtectedUntil")
	if type(protectedUntil) == "number" and protectedUntil > t then
		protectedLabel.Visible = true
		protectedLabel.Text = ClientState.text("hud.protected", { time = Format.time(protectedUntil - t) })
	else
		protectedLabel.Visible = false
	end
	-- Pfeil ueber der eigenen Basis, solange man traegt
	if carrying and base and base.PrimaryPart then
		local bob = math.sin(os.clock() * 4) * 1.5
		homeArrow.CFrame = base.PrimaryPart.CFrame * CFrame.new(0, 22 + bob, 0) * CFrame.Angles(0, os.clock() * 2, 0)
		homeArrow.Transparency = 0
	else
		homeArrow.Transparency = 1
	end
	-- Alarm pulsieren lassen
	if ownerAlarmActive then
		alarm.TextColor3 = if math.floor(os.clock() * 4) % 2 == 0 then Theme.Colors.Bad else Theme.Colors.Text
	end
end

-- Kuppeln der Basen ein-/ausblenden
local function updateDomes()
	local bases = Workspace:FindFirstChild("Bases")
	if not bases then
		return
	end
	local t = now()
	for _, base in bases:GetChildren() do
		local dome = base:FindFirstChild("ShieldDome")
		if dome and dome:IsA("BasePart") then
			local untilTime = base:GetAttribute("ShieldUntil")
			dome.Transparency = if type(untilTime) == "number" and untilTime > t then 0.55 else 1
		end
	end
end

function StealController.init(gui: ScreenGui)
	alarm = Ui.label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 290),
		Size = UDim2.new(0.9, 0, 0, 52),
		TextColor3 = Theme.Colors.Bad,
		Visible = false,
		ZIndex = 5,
		Parent = gui,
	})
	squeakButton = Ui.new("TextButton", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -150),
		Size = UDim2.fromOffset(150, 150),
		BackgroundColor3 = Color3.fromRGB(96, 178, 64),
		Font = Theme.Font,
		TextScaled = true,
		TextColor3 = Theme.Colors.Text,
		Text = "🥒\n" .. ClientState.text("steal.squeak"),
		Visible = false,
		ZIndex = 6,
		Parent = gui,
	}, { Ui.corner(75), Ui.stroke(5) })
	local squeakScale = Ui.new("UIScale", { Parent = squeakButton })
	squeakButton.Activated:Connect(function()
		Net.get("Squeak"):FireServer()
		squeakScale.Scale = 0.8
		TweenService:Create(squeakScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end)

	shieldButton = Ui.new("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 80),
		Size = UDim2.fromOffset(130, 52),
		BackgroundColor3 = Theme.Colors.Good,
		Font = Theme.Font,
		TextScaled = true,
		TextColor3 = Theme.Colors.Text,
		Text = "",
		Parent = gui,
	}, {
		Ui.corner(16),
		Ui.stroke(4),
		Ui.new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }),
	})
	shieldButton.Activated:Connect(function()
		Net.get("Shield"):FireServer()
	end)

	protectedLabel = Ui.label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 76),
		Size = UDim2.fromOffset(260, 26),
		TextColor3 = Theme.Colors.Sky,
		Visible = false,
		Parent = gui,
	})

	homeArrow = Instance.new("Part")
	homeArrow.Name = "HomeArrow"
	homeArrow.Size = Vector3.new(4, 4, 4)
	homeArrow.Shape = Enum.PartType.Ball
	homeArrow.Material = Enum.Material.Neon
	homeArrow.Color = Theme.Colors.Good
	homeArrow.Anchored = true
	homeArrow.CanCollide = false
	homeArrow.CanQuery = false
	homeArrow.CanTouch = false
	homeArrow.Transparency = 1
	homeArrow.Parent = Workspace

	Net.get("StealState").OnClientEvent:Connect(onState)
	Net.get("SqueakFx").OnClientEvent:Connect(onSqueakFx)
	ClientState.LanguageChanged:Connect(function()
		squeakButton.Text = "🥒\n" .. ClientState.text("steal.squeak")
	end)

	local last = 0
	RunService.Heartbeat:Connect(function()
		updateHud()
		if os.clock() - last > 0.25 then
			last = os.clock()
			updateDomes()
		end
	end)
end

return StealController
