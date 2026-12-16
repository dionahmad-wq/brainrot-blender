--!strict
-- Shop-Fenster: Stellplaetze und Rebirth (nur Muenzen) und Gamepaesse mit festen Preisen.
-- Bewusst ohne Countdown, Rabatt-Tricks oder Draengeln.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared.Assets)
local Config = require(Shared.Config)
local Creatures = require(Shared.Creatures)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local Shop = require(Shared.Shop)

local ClientState = require(script.Parent.Parent.ClientState)
local Menu = require(script.Parent.Menu)
local Panels = require(script.Parent.Panels)
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)

local ShopPanel = {}

local PASS_ORDER = { "VIP", "ExtraSlots", "DoubleCoins", "Radio" }
local PASS_ATTRIBUTE = { VIP = "VipPass", ExtraSlots = "SlotPass", DoubleCoins = "CoinPass", Radio = "RadioPass" }
local rebirthArmed = false
local radioSound: Sound? = nil

local function openRadio()
	Panels.open("radio", ClientState.text("radio.title"), function(content)
		Ui.new("UIListLayout", { Padding = UDim.new(0, 6), Parent = content })
		if #Assets.Music == 0 then
			Ui.label({
				Text = ClientState.text("radio.empty"),
				Size = UDim2.new(1, 0, 0, 40),
				ZIndex = 43,
				Parent = content,
			})
		end
		for _, song in Assets.Music do
			local button = Panels.button("▶ " .. song.name, Theme.Colors.Sky, content, {
				Size = UDim2.new(1, 0, 0, 50),
			})
			button.Activated:Connect(function()
				if radioSound then
					radioSound:Destroy()
				end
				local sound = Instance.new("Sound")
				sound.SoundId = song.id
				sound.Looped = true
				sound.Volume = 0.4
				sound.Parent = SoundService
				sound:Play()
				radioSound = sound
			end)
		end
		local stop = Panels.button(ClientState.text("radio.stop"), Theme.Colors.Bad, content, {
			Size = UDim2.new(1, 0, 0, 50),
		})
		stop.Activated:Connect(function()
			if radioSound then
				radioSound:Destroy()
				radioSound = nil
			end
		end)
	end)
end

local function section(parent: Instance, text: string, order: number)
	Ui.label({
		Text = text,
		Size = UDim2.new(1, 0, 0, 34),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Theme.Colors.Coin,
		LayoutOrder = order,
		ZIndex = 43,
		Parent = parent,
	})
end

local function open()
	rebirthArmed = false
	Panels.open("shop", ClientState.text("shop.title"), function(content)
		local list = Ui.new("ScrollingFrame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 6,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.new(),
			ZIndex = 43,
			Parent = content,
		}, {
			Ui.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local data = ClientState.data
		local player = Players.LocalPlayer
		local slotsBought = data.slotsBought or 0
		local rebirths = data.rebirths or 0
		local coins = data.coins or 0

		-- Stellplaetze
		local slots = Creatures.slotCount(slotsBought, player:GetAttribute("SlotPass") == true)
		section(list, ClientState.text("shop.slots", { count = slots }), 1)
		local price = Shop.slotPrice(slotsBought)
		local slotButton = Panels.button(
			if price
				then ClientState.text("shop.buySlot", { price = Format.short(price) })
				else ClientState.text("shop.slotsMax"),
			if price and coins >= price then Theme.Colors.Good else Color3.fromRGB(130, 130, 150),
			list,
			{ Size = UDim2.new(1, 0, 0, 56), LayoutOrder = 2 }
		)
		slotButton.Activated:Connect(function()
			if price then
				Net.get("BuySlot"):FireServer()
				task.delay(0.4, function()
					if Panels.isOpen("shop") then
						Panels.close()
						open()
					end
				end)
			end
		end)

		-- Rebirth
		section(list, ClientState.text("shop.rebirth"), 3)
		Ui.label({
			Text = ClientState.text("shop.rebirthInfo", {
				now = string.format("%.1f", Shop.rebirthMultiplier(rebirths)),
				next = string.format("%.1f", Shop.rebirthMultiplier(rebirths + 1)),
			}),
			Size = UDim2.new(1, 0, 0, 40),
			LayoutOrder = 4,
			ZIndex = 43,
			Parent = list,
		})
		local cost = Shop.rebirthCost(rebirths)
		local rebirthButton = Panels.button(
			ClientState.text("shop.rebirthButton", { price = Format.short(cost) }),
			if coins >= cost then Theme.Colors.Accent else Color3.fromRGB(130, 130, 150),
			list,
			{ Size = UDim2.new(1, 0, 0, 56), LayoutOrder = 5 }
		)
		rebirthButton.Activated:Connect(function()
			if coins < cost then
				return
			end
			-- Sicherheitsabfrage: zweimal tippen
			if not rebirthArmed then
				rebirthArmed = true
				rebirthButton.Text = ClientState.text("shop.rebirthConfirm")
				rebirthButton.BackgroundColor3 = Theme.Colors.Bad
				return
			end
			Net.get("Rebirth"):FireServer()
			Panels.close()
		end)

		-- Gamepaesse
		section(list, ClientState.text("shop.passes"), 6)
		local anyPass = false
		for index, name in PASS_ORDER do
			local id = (Config.Gamepasses :: any)[name] :: number
			if id > 0 then
				anyPass = true
				local ownedPass = player:GetAttribute(PASS_ATTRIBUTE[name]) == true
				local label = ClientState.text("pass." .. name)
				local button = Panels.button(
					if ownedPass then label .. " ✓ " .. ClientState.text("shop.owned") else label,
					if ownedPass then Color3.fromRGB(120, 120, 150) else Theme.Colors.Sky,
					list,
					{ Size = UDim2.new(1, 0, 0, 52), LayoutOrder = 6 + index }
				)
				button.Activated:Connect(function()
					if ownedPass then
						if name == "Radio" then
							openRadio()
						end
						return
					end
					MarketplaceService:PromptGamePassPurchase(player, id)
				end)
			end
		end
		if not anyPass then
			Ui.label({
				Text = ClientState.text("shop.noPasses"),
				Size = UDim2.new(1, 0, 0, 30),
				LayoutOrder = 7,
				ZIndex = 43,
				Parent = list,
			})
		end
	end)
end

function ShopPanel.init()
	Menu.register("shop", open)
end

return ShopPanel
