--!strict
-- Hauptanzeige: Muenzen oben in der Mitte (zaehlen hoch), Rucksack mit Zutaten links.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Creatures = require(Shared.Creatures)
local Format = require(Shared.Format)
local IngredientArt = require(Shared.IngredientArt)

local ClientState = require(script.Parent.Parent.ClientState)
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)

local Hud = {}

local coinLabel: TextLabel
local coinScale: UIScale
local coinFrame: Frame
local perSecondLabel: TextLabel
local backpackList: ScrollingFrame
local backpackTitle: TextLabel
local displayedCoins = 0
local targetCoins = 0
local chips: { [string]: GuiObject } = {}

-- Signal, wenn ein Rucksack-Chip angetippt wird (fuer den Mixer in Etappe b)
Hud.ChipPressed = nil :: ((ingredientId: string) -> ())?

local function pop(scale: UIScale, size: number?)
	scale.Scale = size or 1.25
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
end

local function floatingText(text: string, color: Color3)
	local label = Ui.label({
		Text = text,
		TextColor3 = color,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(160, 34),
		Parent = coinFrame,
	})
	local tween = TweenService:Create(label, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 1, 40),
		TextTransparency = 1,
	})
	tween:Play()
	tween.Completed:Once(function()
		label:Destroy()
	end)
end

local function buildCoins(gui: ScreenGui)
	coinFrame = Ui.new("Frame", {
		Name = "Coins",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(230, 62),
		BackgroundColor3 = Theme.Colors.Coin,
		Parent = gui,
	}, { Ui.corner(31), Ui.stroke(4) })
	coinScale = Ui.new("UIScale", { Parent = coinFrame })
	-- Muenz-Symbol (gezeichnet, kein Bild noetig)
	local icon = Ui.new("Frame", {
		Size = UDim2.fromOffset(48, 48),
		Position = UDim2.fromOffset(8, 7),
		BackgroundColor3 = Color3.fromRGB(255, 235, 120),
		Parent = coinFrame,
	}, { Ui.corner(24), Ui.stroke(3, Theme.Colors.CoinDark) })
	Ui.label({
		Text = "$",
		Size = UDim2.fromScale(1, 1),
		TextColor3 = Theme.Colors.CoinDark,
		Parent = icon,
	})
	perSecondLabel = Ui.label({
		Text = "",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 2),
		Size = UDim2.fromOffset(150, 22),
		TextColor3 = Theme.Colors.Good,
		Parent = coinFrame,
	})
	coinLabel = Ui.label({
		Text = "0",
		Position = UDim2.fromOffset(62, 6),
		Size = UDim2.new(1, -74, 1, -12),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = coinFrame,
	})
end

local function buildBackpack(gui: ScreenGui)
	local panel = Ui.new("Frame", {
		Name = "Backpack",
		Position = UDim2.fromOffset(8, 80),
		Size = UDim2.new(0, 86, 0.6, -40),
		BackgroundColor3 = Color3.fromRGB(40, 30, 80),
		BackgroundTransparency = 0.25,
		Parent = gui,
	}, { Ui.corner(16), Ui.stroke(3) })
	backpackTitle = Ui.label({
		Text = "",
		Size = UDim2.new(1, -8, 0, 22),
		Position = UDim2.fromOffset(4, 4),
		Parent = panel,
	})
	backpackList = Ui.new("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 30),
		Size = UDim2.new(1, 0, 1, -34),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = panel,
	}, {
		Ui.new("UIListLayout", {
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 6),
		}),
	})
end

local function makeChip(id: string, count: number): GuiObject
	local chip = Ui.new("TextButton", {
		Name = id,
		Size = UDim2.fromOffset(70, 70),
		BackgroundColor3 = Theme.Colors.Panel,
		AutoButtonColor = true,
		Text = "",
		LayoutOrder = Config.getIngredientIndex(id) or 99,
		Parent = backpackList,
	}, { Ui.corner(14), Ui.stroke(3) })
	Ui.viewport(IngredientArt.build(id), IngredientArt.height(id), chip)
	Ui.label({
		Name = "Count",
		Text = "x" .. count,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -2, 1, 0),
		Size = UDim2.fromOffset(40, 24),
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 3,
		Parent = chip,
	})
	Ui.new("UIScale", { Parent = chip })
	chip.Activated:Connect(function()
		local callback = Hud.ChipPressed
		if callback then
			callback(id)
		end
	end)
	return chip
end

local function refreshBackpack()
	local ingredients = (ClientState.data.ingredients or {}) :: { [string]: number }
	backpackTitle.Text = ClientState.text("hud.backpack")
	-- entfernen, was nicht mehr da ist
	for id, chip in chips do
		if not ingredients[id] or ingredients[id] <= 0 then
			chip:Destroy()
			chips[id] = nil
		end
	end
	for id, count in ingredients do
		if count > 0 then
			local chip = chips[id]
			if not chip then
				chip = makeChip(id, count)
				chips[id] = chip
				pop(chip:FindFirstChildOfClass("UIScale") :: UIScale, 1.4)
			else
				local label = chip:FindFirstChild("Count") :: TextLabel
				if label.Text ~= "x" .. count then
					label.Text = "x" .. count
					pop(chip:FindFirstChildOfClass("UIScale") :: UIScale, 1.3)
				end
			end
		end
	end
end

-- Ausgewaehlte Zutaten (fuer den Mixer) dick gelb umranden
local selected: { [string]: number } = {}
local function applySelection()
	for id, chip in chips do
		local stroke = chip:FindFirstChildOfClass("UIStroke")
		local count = selected[id]
		if stroke then
			stroke.Color = if count then Theme.Colors.Coin else Theme.Colors.Outline
			stroke.Thickness = if count then 6 else 3
		end
		chip.BackgroundColor3 = if count then Color3.fromRGB(255, 245, 190) else Theme.Colors.Panel
	end
end

function Hud.setSelected(ids: { string })
	table.clear(selected)
	for _, id in ids do
		selected[id] = (selected[id] or 0) + 1
	end
	applySelection()
end

-- Kurz aufblinken lassen, wenn etwas dazukommt
function Hud.flashChip(id: string)
	local chip = chips[id]
	if chip then
		pop(chip:FindFirstChildOfClass("UIScale") :: UIScale, 1.5)
	end
end

function Hud.init(gui: ScreenGui)
	buildCoins(gui)
	buildBackpack(gui)

	ClientState.Changed:Connect(function(key, value)
		if key == "coins" and type(value) == "number" then
			local difference = value - targetCoins
			local first = targetCoins == 0 and displayedCoins == 0
			targetCoins = value
			if first then
				displayedCoins = value
			elseif difference > 0 then
				floatingText("+" .. Format.short(difference), Theme.Colors.Good)
				pop(coinScale, 1.15)
			elseif difference < 0 then
				floatingText("-" .. Format.short(-difference), Theme.Colors.Bad)
			end
		elseif key == "ingredients" then
			refreshBackpack()
		end
		if key == "creatures" or key == "rebirths" then
			local total = 0
			for _, record in ClientState.data.creatures or {} do
				if record.slot then
					total += Creatures.income(
						record.kind,
						record.rarity,
						record.mutation,
						ClientState.data.rebirths or 0
					)
				end
			end
			perSecondLabel.Text = if total > 0
				then ClientState.text("hud.perSecond", {
					amount = if total < 10 then string.format("%.1f", total) else Format.short(total),
				})
				else ""
		end
	end)
	ClientState.LanguageChanged:Connect(refreshBackpack)
	ClientState.Changed:Connect(function(key)
		if key == "ingredients" then
			applySelection()
		end
	end)

	-- Zahlen zaehlen sichtbar hoch
	RunService.RenderStepped:Connect(function(dt)
		if displayedCoins ~= targetCoins then
			local step = (targetCoins - displayedCoins) * math.min(1, dt * 8)
			if math.abs(targetCoins - displayedCoins) < 1 then
				displayedCoins = targetCoins
			else
				displayedCoins += step
			end
		end
		coinLabel.Text = Format.short(displayedCoins)
	end)
	refreshBackpack()
end

return Hud
