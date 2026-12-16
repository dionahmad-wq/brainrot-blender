--!strict
-- Spielstand jedes Spielers: Laden und Speichern mit DataStoreService.
--  * Session-Lock: ein Spielstand ist immer nur auf einem Server offen (kein Verdoppeln durch Serverwechsel)
--  * Wiederholung mit Wartezeit, wenn Roblox-Speicher kurz nicht antwortet
--  * Autosave jede Minute, Speichern beim Verlassen und beim Herunterfahren (BindToClose)
--  * Klappt das Laden gar nicht, spielt man mit einem Gast-Spielstand, der NIE gespeichert wird
--    (so wird ein echter Spielstand nie mit leeren Daten ueberschrieben).
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local DataTemplate = require(Shared.DataTemplate)
local Lang = require(Shared.Lang)
local Net = require(Shared.Net)
local SessionLock = require(Shared.SessionLock)
local Signal = require(Shared.Signal)

type PlayerData = DataTemplate.PlayerData

type Profile = {
	data: PlayerData,
	canSave: boolean,
	joinClock: number,
	saving: boolean,
}

local PlayerDataService = {}

local profiles: { [Player]: Profile } = {}
local store: DataStore? = nil
local jobId = if game.JobId ~= "" then game.JobId else "studio"

PlayerDataService.Loaded = Signal.new() :: Signal.Signal<Player, PlayerData>
PlayerDataService.Removing = Signal.new() :: Signal.Signal<Player, PlayerData>

-- Diese Felder darf der Client sehen (alles andere bleibt auf dem Server)
local CLIENT_FIELDS = {
	"coins",
	"totalEarned",
	"ingredients",
	"creatures",
	"slotsBought",
	"rebirths",
	"discovered",
	"bookRewards",
	"lastDaily",
	"dailyStreak",
	"tutorialDone",
	"language",
}

local function keyFor(player: Player): string
	return Config.Save.KeyPrefix .. player.UserId
end

function PlayerDataService.get(player: Player): PlayerData?
	local profile = profiles[player]
	return if profile then profile.data else nil
end

function PlayerDataService.canSave(player: Player): boolean
	local profile = profiles[player]
	return profile ~= nil and profile.canSave
end

-- Schickt die genannten Felder (oder alle erlaubten) an den Client.
function PlayerDataService.push(player: Player, fields: { string }?)
	local data = PlayerDataService.get(player)
	if not data then
		return
	end
	local patch = {}
	for _, field in fields or CLIENT_FIELDS do
		if table.find(CLIENT_FIELDS, field) then
			patch[field] = (data :: any)[field]
		end
	end
	Net.get("State"):FireClient(player, patch)
end

local function updateLeaderstats(player: Player, data: PlayerData)
	local stats = player:FindFirstChild("leaderstats")
	local coins = stats and stats:FindFirstChild("Coins")
	if coins and coins:IsA("NumberValue") then
		coins.Value = math.floor(data.coins)
	end
end

-- Muenzen gutschreiben. `countAsEarned` = false z. B. bei Rueckerstattungen.
function PlayerDataService.addCoins(player: Player, amount: number, countAsEarned: boolean?)
	local data = PlayerDataService.get(player)
	if not data or amount ~= amount or amount <= 0 or amount == math.huge then
		return
	end
	data.coins += amount
	if countAsEarned ~= false then
		data.totalEarned += amount
	end
	updateLeaderstats(player, data)
	PlayerDataService.push(player, { "coins", "totalEarned" })
end

-- Zieht Muenzen ab, wenn genug da sind. Gibt true bei Erfolg zurueck.
function PlayerDataService.trySpend(player: Player, amount: number): boolean
	local data = PlayerDataService.get(player)
	if not data or amount ~= amount or amount < 0 then
		return false
	end
	if data.coins < amount then
		return false
	end
	data.coins -= amount
	updateLeaderstats(player, data)
	PlayerDataService.push(player, { "coins" })
	return true
end

function PlayerDataService.setCoins(player: Player, amount: number)
	local data = PlayerDataService.get(player)
	if not data then
		return
	end
	data.coins = math.max(0, amount)
	updateLeaderstats(player, data)
	PlayerDataService.push(player, { "coins" })
end

function PlayerDataService.canAddIngredient(player: Player): boolean
	local data = PlayerDataService.get(player)
	return data ~= nil and DataTemplate.ingredientCount(data) < Config.Inventory.MaxIngredients
end

function PlayerDataService.addIngredient(player: Player, id: string)
	local data = PlayerDataService.get(player)
	if not data or not Config.getIngredient(id) then
		return
	end
	data.ingredients[id] = (data.ingredients[id] or 0) + 1
	PlayerDataService.push(player, { "ingredients" })
end

-- Nimmt eine Zutat weg. Gibt true zurueck, wenn sie da war.
function PlayerDataService.removeIngredient(player: Player, id: string): boolean
	local data = PlayerDataService.get(player)
	if not data then
		return false
	end
	local count = data.ingredients[id] or 0
	if count <= 0 then
		return false
	end
	if count == 1 then
		data.ingredients[id] = nil
	else
		data.ingredients[id] = count - 1
	end
	PlayerDataService.push(player, { "ingredients" })
	return true
end

-- Gesamte Spielzeit (gespeichert + diese Sitzung)
function PlayerDataService.playTime(player: Player): number
	local profile = profiles[player]
	if not profile then
		return 0
	end
	return profile.data.playTime + (os.clock() - profile.joinClock)
end

-- Laden / Speichern -------------------------------------------------------------

local function backoff(attempt: number)
	task.wait(math.min(2 ^ attempt, 15))
end

-- Gibt (Erfolg, Daten-oder-nil, gesperrt) zurueck
local function loadFromStore(key: string): (boolean, any, boolean)
	local dataStore = store
	if not dataStore then
		return false, nil, false
	end
	local loaded: any = nil
	local locked = false
	local ok, err = pcall(function()
		dataStore:UpdateAsync(key, function(stored: any)
			locked = false
			if SessionLock.decide(stored, jobId, os.time(), Config.Save.LockTimeout) == "locked" then
				locked = true
				return nil -- nichts schreiben
			end
			local value = if type(stored) == "table" then stored else {}
			loaded = value.data
			value.lock = { jobId = jobId, time = os.time() }
			return value
		end)
	end)
	if not ok then
		warn("[PlayerDataService] Laden fehlgeschlagen:", err)
		return false, nil, false
	end
	return true, loaded, locked
end

-- Speichert den Spielstand. `release` = Lock freigeben (beim Verlassen).
function PlayerDataService.save(player: Player, release: boolean?): boolean
	local profile = profiles[player]
	local dataStore = store
	if not profile or not profile.canSave or not dataStore then
		return false
	end
	-- Spielzeit fortschreiben
	local now = os.clock()
	profile.data.playTime += now - profile.joinClock
	profile.joinClock = now
	profile.data.lastOnline = os.time()
	local snapshot = DataTemplate.deepCopy(profile.data)
	local key = keyFor(player)
	for attempt = 1, Config.Save.SaveAttempts do
		local blocked = false
		local ok, err = pcall(function()
			dataStore:UpdateAsync(key, function(stored: any)
				if not SessionLock.canWrite(stored, jobId) then
					blocked = true
					return nil
				end
				return {
					data = snapshot,
					lock = if release then nil else { jobId = jobId, time = os.time() },
					savedAt = os.time(),
				}
			end)
		end)
		if ok and not blocked then
			return true
		end
		if blocked then
			warn("[PlayerDataService] Fremder Lock, Speichern abgebrochen fuer", player.UserId)
			return false
		end
		warn(string.format("[PlayerDataService] Speichern Versuch %d fehlgeschlagen: %s", attempt, tostring(err)))
		if attempt < Config.Save.SaveAttempts then
			backoff(attempt)
		end
	end
	return false
end

-- Speichert, ohne zu warten (z. B. direkt nach dem Klauen)
function PlayerDataService.saveSoon(player: Player)
	local profile = profiles[player]
	if not profile or profile.saving then
		return
	end
	profile.saving = true
	task.spawn(function()
		PlayerDataService.save(player, false)
		profile.saving = false
	end)
end

local function setupLeaderstats(player: Player, data: PlayerData)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local coins = Instance.new("NumberValue")
	coins.Name = "Coins"
	coins.Value = math.floor(data.coins)
	coins.Parent = stats
	stats.Parent = player
end

local function kickText(key: string): string
	return Lang.get("en", key) .. " / " .. Lang.get("de", key)
end

local function onPlayerAdded(player: Player)
	local key = keyFor(player)
	local data: PlayerData? = nil
	local canSave = false
	local lockedTooLong = false

	if store then
		for attempt = 1, Config.Save.LoadAttempts do
			local ok, loaded, locked = loadFromStore(key)
			if ok and not locked then
				data = DataTemplate.reconcile(if type(loaded) == "table" then loaded else DataTemplate.new() :: any)
				canSave = true
				break
			end
			lockedTooLong = locked
			if not player.Parent then
				return
			end
			if attempt < Config.Save.LoadAttempts then
				backoff(attempt)
			end
		end
	end

	if not player.Parent then
		-- Spieler ist waehrend des Ladens gegangen: Lock sofort wieder freigeben
		if canSave and data then
			profiles[player] = { data = data, canSave = true, joinClock = os.clock(), saving = false }
			PlayerDataService.save(player, true)
			profiles[player] = nil
		end
		return
	end

	if not data then
		if lockedTooLong then
			-- Ein anderer Server haelt den Spielstand noch: lieber neu verbinden als Daten riskieren
			player:Kick(kickText("save.locked"))
			return
		end
		-- Speicher nicht erreichbar (oder Studio ohne API-Zugriff): Gast-Spielstand, wird nie gespeichert
		data = DataTemplate.new()
		canSave = false
	end
	assert(data, "Spielstand fehlt")

	if data.firstJoin == 0 then
		data.firstJoin = os.time()
	end
	profiles[player] = { data = data, canSave = canSave, joinClock = os.clock(), saving = false }

	-- Neulingsschutz: in den ersten Minuten Spielzeit kann man nicht beklaut werden
	local protectionLeft = math.max(0, Config.Steal.NewbieProtection - data.playTime)
	player:SetAttribute("ProtectedUntil", Workspace:GetServerTimeNow() + protectionLeft)

	setupLeaderstats(player, data)
	PlayerDataService.Loaded:Fire(player, data)
	PlayerDataService.push(player)
	if not canSave then
		Net.get("Notify"):FireClient(player, "save.offline", nil, "error")
	end
end

local function onPlayerRemoving(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	PlayerDataService.Removing:Fire(player, profile.data)
	PlayerDataService.save(player, true)
	profiles[player] = nil
end

function PlayerDataService.isLoaded(player: Player): boolean
	return profiles[player] ~= nil
end

function PlayerDataService.start()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.Save.StoreName)
	end)
	if ok then
		store = result
	else
		warn("[PlayerDataService] DataStore nicht verfuegbar:", result)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	-- Autosave (verteilt, damit nicht alle gleichzeitig speichern)
	task.spawn(function()
		while true do
			task.wait(Config.Save.AutosaveInterval)
			for _, player in Players:GetPlayers() do
				if profiles[player] then
					task.spawn(PlayerDataService.save, player, false)
					task.wait(0.5)
				end
			end
		end
	end)

	-- Server faehrt herunter: alle speichern und Locks freigeben
	game:BindToClose(function()
		local pending = 0
		for player in profiles do
			pending += 1
			task.spawn(function()
				PlayerDataService.save(player, true)
				pending -= 1
			end)
		end
		local start = os.clock()
		while pending > 0 and os.clock() - start < 25 do
			task.wait(0.2)
		end
	end)
end

return PlayerDataService
