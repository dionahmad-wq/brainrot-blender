--!strict
-- Taegliche Belohnung, Sammelbuch-Meilensteine, Offline-Einnahmen, Sprache, Tutorial.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Format = require(Shared.Format)
local Lang = require(Shared.Lang)
local Net = require(Shared.Net)
local Rewards = require(Shared.Rewards)

local CreatureService = require(script.Parent.CreatureService)
local Guard = require(script.Parent.Guard)
local PlayerDataService = require(script.Parent.PlayerDataService)

local RewardService = {}

local function onClaimDaily(player: Player)
	local data = PlayerDataService.get(player)
	if not data then
		return
	end
	local result = Rewards.daily(data.lastDaily, data.dailyStreak, os.time())
	if not result.ok then
		Guard.notify(player, "daily.wait", { time = Format.time(result.wait) })
		return
	end
	data.lastDaily = os.time()
	data.dailyStreak = result.streak
	local coins = result.coins * (1 + data.rebirths)
	PlayerDataService.addCoins(player, coins)
	PlayerDataService.push(player, { "lastDaily", "dailyStreak" })
	Net.get("BigMessage"):FireClient(player, "daily.claimed", { amount = Format.short(coins) })
end

local function onClaimBook(player: Player, index: unknown)
	if typeof(index) ~= "number" or index % 1 ~= 0 then
		return
	end
	local data = PlayerDataService.get(player)
	if not data then
		return
	end
	local count = Rewards.countDiscovered(data.discovered)
	if not Rewards.canClaimBook(index :: number, count, data.bookRewards) then
		return
	end
	local milestone = Config.Book.Milestones[index :: number]
	data.bookRewards[tostring(milestone.count)] = true
	PlayerDataService.addCoins(player, milestone.coins)
	PlayerDataService.push(player, { "bookRewards" })
	Net.get("BigMessage"):FireClient(player, "book.claimed", { amount = Format.short(milestone.coins) })
end

local function onSetLanguage(player: Player, language: unknown)
	if typeof(language) ~= "string" or not table.find(Lang.Supported, language :: any) then
		return
	end
	local data = PlayerDataService.get(player)
	if data then
		data.language = language :: string
		PlayerDataService.push(player, { "language" })
	end
end

local function onTutorialDone(player: Player)
	local data = PlayerDataService.get(player)
	if data and not data.tutorialDone then
		data.tutorialDone = true
		PlayerDataService.push(player, { "tutorialDone" })
	end
end

-- Offline-Einnahmen beim Beitreten (nachdem die Wesen aufgestellt sind)
local function grantOffline(player: Player)
	local data = PlayerDataService.get(player)
	if not data or not PlayerDataService.canSave(player) then
		return
	end
	local amount = Rewards.offline(data.lastOnline, os.time(), CreatureService.totalIncome(player))
	-- doppelt abholen verhindern: lastOnline sofort auf jetzt setzen
	data.lastOnline = os.time()
	if amount > 0 then
		PlayerDataService.addCoins(player, amount)
		task.delay(2, function()
			if player.Parent then
				Net.get("BigMessage"):FireClient(player, "offline.earned", { amount = Format.short(amount) })
			end
		end)
	end
end

function RewardService.start()
	Guard.connect("ClaimDaily", onClaimDaily)
	Guard.connect("ClaimBook", onClaimBook)
	Guard.connect("SetLanguage", onSetLanguage)
	Guard.connect("TutorialDone", onTutorialDone)
	PlayerDataService.Loaded:Connect(function(player)
		-- kurz warten, damit Basis und Wesen sicher stehen
		task.delay(1, grantOffline, player)
	end)
end

return RewardService
