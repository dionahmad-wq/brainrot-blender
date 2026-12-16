--!strict
-- Shop: Stellplaetze mit Muenzen kaufen und Rebirth. Alles nur mit Muenzen, kein Robux.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Shop = require(Shared.Shop)

local CreatureService = require(script.Parent.CreatureService)
local Guard = require(script.Parent.Guard)
local PlayerDataService = require(script.Parent.PlayerDataService)

local ShopService = {}

local function onBuySlot(player: Player)
	local data = PlayerDataService.get(player)
	if not data then
		return
	end
	local price = Shop.slotPrice(data.slotsBought)
	if not price then
		Guard.notify(player, "shop.slotsMax")
		return
	end
	if not PlayerDataService.trySpend(player, price) then
		Guard.notify(player, "error.coins")
		return
	end
	data.slotsBought += 1
	PlayerDataService.push(player, { "slotsBought" })
	CreatureService.spawnAll(player) -- wartende Wesen bekommen jetzt evtl. einen Platz
	Guard.notify(player, "shop.slotBought", nil, "good")
end

local function onRebirth(player: Player)
	local data = PlayerDataService.get(player)
	if not data then
		return
	end
	-- Waehrend ein eigenes Wesen geklaut wird, kein Rebirth (sonst Chaos beim Uebertragen)
	if CreatureService.anyCarried(player) then
		Guard.notify(player, "error.rebirthBusy")
		return
	end
	local cost = Shop.rebirthCost(data.rebirths)
	if data.coins < cost then
		Guard.notify(player, "error.coins")
		return
	end
	-- Zuruecksetzen (Sammelbuch, Belohnungen, Serie und Spielzeit bleiben)
	CreatureService.despawnAll(player)
	data.rebirths += 1
	data.creatures = {}
	data.ingredients = {}
	for _, id in Config.StarterIngredients do
		data.ingredients[id] = (data.ingredients[id] or 0) + 1
	end
	data.slotsBought = 0
	PlayerDataService.setCoins(player, Config.StartCoins)
	PlayerDataService.push(player, { "rebirths", "creatures", "ingredients", "slotsBought" })
	PlayerDataService.saveSoon(player)
	Net.get("BigMessage")
		:FireClient(
			player,
			"shop.rebirthDone",
			{ multi = string.format("%.1f", Shop.rebirthMultiplier(data.rebirths)) }
		)
end

function ShopService.start()
	Guard.connect("BuySlot", onBuySlot)
	Guard.connect("Rebirth", onRebirth)
end

return ShopService
