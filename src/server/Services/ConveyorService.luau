--!strict
-- Das Laufband: Der Server wuerfelt Angebote aus. Wo eine Zutat gerade ist, berechnen Server
-- und Client aus der Startzeit (ConveyorMath). Kaufen entscheidet nur der Server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local ConveyorMath = require(Shared.ConveyorMath)
local Net = require(Shared.Net)
local RateLimiter = require(Shared.RateLimiter)

local Guard = require(script.Parent.Guard)
local PlayerDataService = require(script.Parent.PlayerDataService)

export type Offer = { id: number, ingredient: string, spawnTime: number }

local ConveyorService = {}

local offers: { [number]: Offer } = {}
local nextId = 1
local sinceCheap = 0
local random = Random.new()
local buyLimiter = RateLimiter.new(Config.Conveyor.BuyCooldown)

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function offerList(): { Offer }
	local list = {}
	for _, offer in offers do
		table.insert(list, offer)
	end
	return list
end

local function spawnOffer(spawnTime: number, maxTier: number?)
	-- Damit Neulinge immer etwas kaufen koennen: spaetestens jede 3. Zutat ist billig.
	local limit = maxTier
	if sinceCheap >= 2 then
		limit = 1
	end
	local ingredient = ConveyorMath.rollIngredient(random:NextNumber(), random:NextNumber(), limit)
	local info = Config.getIngredient(ingredient)
	if info and info.tier == 1 then
		sinceCheap = 0
	else
		sinceCheap += 1
	end
	local offer: Offer = { id = nextId, ingredient = ingredient, spawnTime = spawnTime }
	nextId += 1
	offers[offer.id] = offer
	return offer
end

-- Weltposition der Zutat zum Zeitpunkt `time`
local function worldPosition(offer: Offer, time: number): Vector3
	local alpha = ConveyorMath.alpha(offer.spawnTime, time)
	local c = Config.Conveyor
	return Vector3.new(ConveyorMath.xAt(alpha), Config.Map.GroundY + c.BeltHeight + 1.5, c.Z)
end

local function onBuy(player: Player, offerId: unknown)
	-- 1) Typ pruefen
	if typeof(offerId) ~= "number" or offerId ~= offerId or offerId % 1 ~= 0 then
		return
	end
	-- 2) Abklingzeit
	if not buyLimiter:check(player) then
		Guard.notify(player, "error.slow")
		return
	end
	-- 3) Gibt es das Angebot noch?
	local offer = offers[offerId :: number]
	if not offer then
		Guard.notify(player, "error.gone")
		return
	end
	local time = now()
	local alpha = ConveyorMath.alpha(offer.spawnTime, time)
	if alpha < 0 or alpha > 1 then
		Guard.notify(player, "error.gone")
		return
	end
	-- 4) Entfernung (mit etwas Spielraum fuer Verzoegerung im Netz)
	local position = Guard.rootPosition(player)
	if not position then
		return
	end
	local maxDistance = Config.Conveyor.MaxBuyDistance
	local closeNow = (worldPosition(offer, time) - position).Magnitude <= maxDistance
	local closeBefore = (worldPosition(offer, time - 0.6) - position).Magnitude <= maxDistance
	if not closeNow and not closeBefore then
		Guard.notify(player, "error.far")
		return
	end
	-- 5) Platz im Rucksack und genug Muenzen
	local info = Config.getIngredient(offer.ingredient)
	if not info then
		return
	end
	if not PlayerDataService.canAddIngredient(player) then
		Guard.notify(player, "error.full")
		return
	end
	if not PlayerDataService.trySpend(player, info.price) then
		Guard.notify(player, "error.coins")
		return
	end
	-- Erfolg: Angebot entfernen, Zutat geben, allen Bescheid sagen
	offers[offer.id] = nil
	PlayerDataService.addIngredient(player, offer.ingredient)
	Net.get("ConveyorRemove"):FireAllClients(offer.id, player.UserId)
	Net.get("Bought"):FireClient(player, offer.ingredient)
end

local function cleanup()
	local time = now()
	for id, offer in offers do
		if ConveyorMath.alpha(offer.spawnTime, time) > 1.05 then
			offers[id] = nil
		end
	end
end

function ConveyorService.sync(player: Player)
	Net.get("ConveyorSync"):FireClient(player, offerList())
end

function ConveyorService.start()
	local c = Config.Conveyor
	-- Band beim Serverstart schon fuellen (Startzeiten in der Vergangenheit)
	local startTime = now()
	local count = math.floor(c.TravelTime / c.SpawnInterval)
	for i = count, 1, -1 do
		spawnOffer(startTime - i * c.SpawnInterval, if i > count - c.StartBurst then 2 else nil)
	end

	Guard.connect("BuyIngredient", onBuy)

	task.spawn(function()
		while true do
			task.wait(c.SpawnInterval)
			cleanup()
			local offer = spawnOffer(now())
			Net.get("ConveyorAdd"):FireAllClients(offer)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		buyLimiter:forget(player)
	end)
end

return ConveyorService
