--!strict
-- Der Mixer: zwei Zutaten rein, Wesen raus. Alles wird auf dem Server entschieden und gewuerfelt.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Creatures = require(Shared.Creatures)
local Net = require(Shared.Net)

local BaseService = require(script.Parent.BaseService)
local CreatureService = require(script.Parent.CreatureService)
local Guard = require(script.Parent.Guard)
local PlayerDataService = require(script.Parent.PlayerDataService)

local MixerService = {}

local busyUntil: { [Player]: number } = {}
local random = Random.new()

local function nearMixer(player: Player): boolean
	local position = Guard.rootPosition(player)
	if not position then
		return false
	end
	local dx = position.X - Config.Mixer.X
	local dz = position.Z - Config.Mixer.Z
	return math.sqrt(dx * dx + dz * dz) <= Config.Mixer.MaxDistance
end

local function onMix(player: Player, a: unknown, b: unknown)
	-- 1) Typen
	if typeof(a) ~= "string" or typeof(b) ~= "string" then
		return
	end
	local idA, idB = a :: string, b :: string
	if not Config.getIngredient(idA) or not Config.getIngredient(idB) then
		return
	end
	local kindKey = Creatures.key(idA, idB)
	if not kindKey then
		Guard.notify(player, "error.same")
		return
	end
	-- 2) Abklingzeit
	local now = os.clock()
	if (busyUntil[player] or 0) > now then
		Guard.notify(player, "error.mixing")
		return
	end
	-- 3) Entfernung und Basis
	if not nearMixer(player) then
		Guard.notify(player, "error.mixerFar")
		return
	end
	if not BaseService.getBaseIndex(player) then
		Guard.notify(player, "error.noBase")
		return
	end
	-- 4) Besitz: hat der Spieler beide Zutaten?
	local data = PlayerDataService.get(player)
	if not data or (data.ingredients[idA] or 0) < 1 or (data.ingredients[idB] or 0) < 1 then
		Guard.notify(player, "error.missing")
		return
	end
	-- 5) Platz in der Basis
	if not CreatureService.freeSlot(player) then
		Guard.notify(player, "error.baseFull")
		return
	end
	if Config.Mixer.Cost > 0 and not PlayerDataService.trySpend(player, Config.Mixer.Cost) then
		Guard.notify(player, "error.coins")
		return
	end

	-- Ab hier gibt es kein Zurueck: Zutaten weg, Wesen anlegen (alles ohne Warten dazwischen)
	PlayerDataService.removeIngredient(player, idA)
	PlayerDataService.removeIngredient(player, idB)
	local kind = Creatures.getKind(kindKey)
	assert(kind, "Wesen fehlt")
	local rarity = Creatures.rollRarity(kind.body, kind.head, random:NextNumber())
	local mutation = Creatures.rollMutation(random:NextNumber(), random:NextNumber())
	local uid, record, isNew = CreatureService.create(player, kindKey, rarity, mutation)
	if not uid or not record then
		-- sollte wegen Schritt 5 nie passieren; Zutaten zurueckgeben
		PlayerDataService.addIngredient(player, idA)
		PlayerDataService.addIngredient(player, idB)
		return
	end
	busyUntil[player] = now + Config.Mixer.Cooldown

	Net.get("MixFx"):FireAllClients(player.UserId, kind.body, kind.head)
	Net.get("MixResult"):FireClient(player, {
		uid = uid,
		kind = kindKey,
		rarity = rarity,
		mutation = mutation,
		income = CreatureService.incomeOf(player, record),
		isNew = isNew,
	})
	if rarity == Config.AnnounceRarity then
		task.delay(Config.Mixer.Duration, function()
			Net.get("Announce"):FireAllClients("announce.rare", { player = player.DisplayName, name = kind.name })
		end)
	end

	-- Nach der Show erscheint das Wesen in der Basis
	task.delay(Config.Mixer.Duration + 0.6, function()
		if player.Parent and PlayerDataService.get(player) then
			local current = PlayerDataService.get(player)
			if current and current.creatures[uid] then
				CreatureService.spawnModel(player, uid)
			end
		end
	end)
end

function MixerService.start()
	Guard.connect("Mix", onMix)
	Players.PlayerRemoving:Connect(function(player)
		busyUntil[player] = nil
	end)
end

return MixerService
