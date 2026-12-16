--!strict
-- Haelt den Spielstand jedes Spielers im Speicher und schickt Aenderungen an den Client.
-- Etappe a: nur im Speicher. Etappe c: Speichern mit DataStoreService (Session-Lock usw.).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local DataTemplate = require(Shared.DataTemplate)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)

type PlayerData = DataTemplate.PlayerData

local PlayerDataService = {}

local profiles: { [Player]: PlayerData } = {}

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

function PlayerDataService.get(player: Player): PlayerData?
	return profiles[player]
end

-- Schickt die genannten Felder (oder alle erlaubten) an den Client.
function PlayerDataService.push(player: Player, fields: { string }?)
	local data = profiles[player]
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

function PlayerDataService.addCoins(player: Player, amount: number)
	local data = profiles[player]
	if not data or amount ~= amount or amount <= 0 or amount == math.huge then
		return
	end
	data.coins += amount
	data.totalEarned += amount
	updateLeaderstats(player, data)
	PlayerDataService.push(player, { "coins", "totalEarned" })
end

-- Zieht Muenzen ab, wenn genug da sind. Gibt true bei Erfolg zurueck.
function PlayerDataService.trySpend(player: Player, amount: number): boolean
	local data = profiles[player]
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

function PlayerDataService.canAddIngredient(player: Player): boolean
	local data = profiles[player]
	return data ~= nil and DataTemplate.ingredientCount(data) < Config.Inventory.MaxIngredients
end

function PlayerDataService.addIngredient(player: Player, id: string)
	local data = profiles[player]
	if not data or not Config.getIngredient(id) then
		return
	end
	data.ingredients[id] = (data.ingredients[id] or 0) + 1
	PlayerDataService.push(player, { "ingredients" })
end

-- Nimmt eine Zutat weg. Gibt true zurueck, wenn sie da war.
function PlayerDataService.removeIngredient(player: Player, id: string): boolean
	local data = profiles[player]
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

local function onPlayerAdded(player: Player)
	local data = DataTemplate.new()
	data.firstJoin = os.time()
	profiles[player] = data

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local coins = Instance.new("NumberValue")
	coins.Name = "Coins"
	coins.Value = math.floor(data.coins)
	coins.Parent = stats
	stats.Parent = player

	PlayerDataService.Loaded:Fire(player, data)
end

local function onPlayerRemoving(player: Player)
	local data = profiles[player]
	if data then
		PlayerDataService.Removing:Fire(player, data)
	end
	profiles[player] = nil
end

function PlayerDataService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return PlayerDataService
