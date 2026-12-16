--!strict
-- Zeigt die Zutaten auf dem Laufband. Die Position berechnet jeder Client selbst aus der
-- Startzeit (wie der Server), darum ist das Band fluessig und kostet kein Netz.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local ConveyorMath = require(Shared.ConveyorMath)
local Format = require(Shared.Format)
local IngredientArt = require(Shared.IngredientArt)
local Net = require(Shared.Net)

local ClientState = require(script.Parent.Parent.ClientState)
local Effects = require(script.Parent.Effects)
local Theme = require(script.Parent.Parent.UI.Theme)
local Ui = require(script.Parent.Parent.UI.Ui)

type Offer = { id: number, ingredient: string, spawnTime: number }
type Item = { offer: Offer, model: Model, prompt: ProximityPrompt, price: TextLabel, spin: number }

local ConveyorView = {}

local items: { [number]: Item } = {}
local folder = Instance.new("Folder")
folder.Name = "ConveyorItems"
folder.Parent = Workspace

local function isValidOffer(offer: any): boolean
	return type(offer) == "table"
		and type(offer.id) == "number"
		and type(offer.ingredient) == "string"
		and type(offer.spawnTime) == "number"
		and Config.getIngredient(offer.ingredient) ~= nil
end

local function updatePriceColor(item: Item)
	local info = Config.getIngredient(item.offer.ingredient)
	local coins = ClientState.data.coins or 0
	if info then
		item.price.TextColor3 = if coins >= info.price then Theme.Colors.Text else Theme.Colors.Bad
	end
end

local function updateTexts(item: Item)
	item.prompt.ActionText = ClientState.text("conveyor.buy")
	item.prompt.ObjectText = ClientState.ingredientName(item.offer.ingredient)
end

local function removeItem(id: number, withPoof: boolean)
	local item = items[id]
	if not item then
		return
	end
	items[id] = nil
	if withPoof and item.model.PrimaryPart then
		Effects.poof(item.model.PrimaryPart.Position + Vector3.new(0, 1.5, 0), nil, 8)
	end
	item.model:Destroy()
end

local function addItem(offer: Offer)
	if items[offer.id] then
		return
	end
	local info = Config.getIngredient(offer.ingredient)
	if not info then
		return
	end
	local model = IngredientArt.build(offer.ingredient, 1)
	local root = model.PrimaryPart :: BasePart
	local height = IngredientArt.height(offer.ingredient)

	-- Preisschild (waechst mit der Entfernung mit, darum in Studs)
	local billboard = Ui.new("BillboardGui", {
		Size = UDim2.fromScale(4.5, 1.6),
		StudsOffset = Vector3.new(0, height + 1.2, 0),
		AlwaysOnTop = false,
		LightInfluence = 0,
		MaxDistance = 90,
		Parent = root,
	})
	local tag = Ui.new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(40, 30, 80),
		BackgroundTransparency = 0.15,
		Parent = billboard,
	}, { Ui.corner(10) })
	local price = Ui.label({
		Text = "$ " .. Format.short(info.price),
		Size = UDim2.fromScale(0.92, 0.86),
		Position = UDim2.fromScale(0.04, 0.07),
		Parent = tag,
	})

	local prompt = Ui.new("ProximityPrompt", {
		HoldDuration = 0,
		MaxActivationDistance = 11,
		RequiresLineOfSight = false,
		Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton,
		KeyboardKeyCode = Enum.KeyCode.E,
		UIOffset = Vector2.new(0, -30),
		Parent = root,
	})
	prompt.Triggered:Connect(function()
		Net.get("BuyIngredient"):FireServer(offer.id)
	end)

	local item: Item = { offer = offer, model = model, prompt = prompt, price = price, spin = math.random() * 6 }
	items[offer.id] = item
	updateTexts(item)
	updatePriceColor(item)
	model.Parent = folder
end

local function step()
	local now = Workspace:GetServerTimeNow()
	local c = Config.Conveyor
	local y = Config.Map.GroundY + c.BeltHeight
	for id, item in items do
		local alpha = ConveyorMath.alpha(item.offer.spawnTime, now)
		if alpha > 1.02 then
			removeItem(id, false)
		else
			local x = ConveyorMath.xAt(math.clamp(alpha, 0, 1))
			local bob = math.sin(now * 3 + item.spin) * 0.15
			local visible = alpha >= 0
			local cf = CFrame.new(x, y + 0.1 + bob, c.Z) * CFrame.Angles(0, now * 0.8 + item.spin, 0)
			if not visible then
				cf = CFrame.new(0, -100, 0)
			end
			item.model:PivotTo(cf)
		end
	end
end

function ConveyorView.init()
	Net.get("ConveyorSync").OnClientEvent:Connect(function(list: any)
		if type(list) ~= "table" then
			return
		end
		for id in items do
			removeItem(id, false)
		end
		for _, offer in list do
			if isValidOffer(offer) then
				addItem(offer)
			end
		end
	end)
	Net.get("ConveyorAdd").OnClientEvent:Connect(function(offer: any)
		if isValidOffer(offer) then
			addItem(offer)
		end
	end)
	Net.get("ConveyorRemove").OnClientEvent:Connect(function(id: any, buyerUserId: any)
		if type(id) == "number" then
			removeItem(id, true)
		end
		if buyerUserId == Players.LocalPlayer.UserId then
			Effects.sound("Plop")
		end
	end)
	ClientState.Changed:Connect(function(key)
		if key == "coins" then
			for _, item in items do
				updatePriceColor(item)
			end
		end
	end)
	ClientState.LanguageChanged:Connect(function()
		for _, item in items do
			updateTexts(item)
		end
	end)
	RunService.RenderStepped:Connect(step)
end

return ConveyorView
