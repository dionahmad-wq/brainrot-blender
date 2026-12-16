--!strict
-- Wesen in den Basen: anlegen, in die Welt stellen, verkaufen, Einnahmen auszahlen.
-- Der Spielstand (data.creatures) ist die Wahrheit, die Models in der Welt nur die Anzeige.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local CreatureArt = require(Shared.CreatureArt)
local Creatures = require(Shared.Creatures)
local DataTemplate = require(Shared.DataTemplate)

local BaseService = require(script.Parent.BaseService)
local Guard = require(script.Parent.Guard)
local PlayerDataService = require(script.Parent.PlayerDataService)

type CreatureRecord = DataTemplate.CreatureRecord

local CreatureService = {}

local folder = Instance.new("Folder")
folder.Name = "Creatures"
folder.Parent = Workspace

local models: { [string]: Model } = {}

-- Gamepass "+4 Stellplaetze" kommt in Etappe e
function CreatureService.slotCount(player: Player): number
	local data = PlayerDataService.get(player)
	local hasPass = player:GetAttribute("SlotPass") == true
	return Creatures.slotCount(if data then data.slotsBought else 0, hasPass)
end

function CreatureService.freeSlot(player: Player): number?
	local data = PlayerDataService.get(player)
	if not data then
		return nil
	end
	return Creatures.freeSlot(data.creatures, CreatureService.slotCount(player))
end

function CreatureService.incomeOf(player: Player, record: CreatureRecord): number
	local data = PlayerDataService.get(player)
	return Creatures.income(record.kind, record.rarity, record.mutation, if data then data.rebirths else 0)
end

local function onSellTriggered(player: Player, model: Model)
	local uid = model:GetAttribute("Uid")
	if type(uid) ~= "string" or model:GetAttribute("OwnerUserId") ~= player.UserId then
		return
	end
	local data = PlayerDataService.get(player)
	local record = data and data.creatures[uid]
	if not data or not record then
		return
	end
	local position = Guard.rootPosition(player)
	local root = model.PrimaryPart
	if not position or not root or (root.Position - position).Magnitude > Config.Creature.SellDistance then
		return
	end
	local value = Creatures.sellValue(record.kind, record.rarity, record.mutation)
	CreatureService.remove(player, uid)
	PlayerDataService.addCoins(player, value)
	Guard.notify(player, "creature.sold", { amount = value }, "good")
end

-- Stellt das Model eines Wesens auf seinen Stellplatz
function CreatureService.spawnModel(player: Player, uid: string)
	local data = PlayerDataService.get(player)
	local record = data and data.creatures[uid]
	local baseIndex = BaseService.getBaseIndex(player)
	if not record or not record.slot or not baseIndex then
		return
	end
	if models[uid] then
		models[uid]:Destroy()
	end
	local home = BaseService.getSlotCFrame(baseIndex, record.slot)
	local model = CreatureArt.build(record.kind, record.rarity, record.mutation)
	model.Name = uid
	model:PivotTo(home)
	model:SetAttribute("Uid", uid)
	model:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("Kind", record.kind)
	model:SetAttribute("Rarity", record.rarity)
	model:SetAttribute("Mutation", record.mutation or "")
	model:SetAttribute("Income", CreatureService.incomeOf(player, record))
	model:SetAttribute("Home", home)

	-- Verkaufen (der Client blendet es bei fremden Wesen aus, der Server prueft trotzdem)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "SellPrompt"
	prompt.ActionText = "Sell"
	prompt.HoldDuration = 0.8
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
	prompt.Parent = model.PrimaryPart
	prompt.Triggered:Connect(function(triggeringPlayer)
		onSellTriggered(triggeringPlayer, model)
	end)

	models[uid] = model
	model.Parent = folder
end

function CreatureService.despawnModel(uid: string)
	local model = models[uid]
	if model then
		models[uid] = nil
		model:Destroy()
	end
end

-- Legt ein neues Wesen im Spielstand an (auf dem ersten freien Platz). Gibt uid und Eintrag zurueck.
-- Das Model wird NICHT sofort gebaut (der Mixer macht erst seine Show).
function CreatureService.create(
	player: Player,
	kindKey: string,
	rarity: string,
	mutation: string?
): (string?, CreatureRecord?, boolean)
	local data = PlayerDataService.get(player)
	if not data or not Creatures.getKind(kindKey) then
		return nil, nil, false
	end
	local slot = CreatureService.freeSlot(player)
	if not slot then
		return nil, nil, false
	end
	local uid = HttpService:GenerateGUID(false)
	local record: CreatureRecord = {
		kind = kindKey,
		rarity = rarity,
		mutation = mutation,
		slot = slot,
		createdAt = os.time(),
	}
	data.creatures[uid] = record
	local isNew = not data.discovered[kindKey]
	data.discovered[kindKey] = true
	PlayerDataService.push(player, { "creatures", "discovered" })
	return uid, record, isNew
end

function CreatureService.remove(player: Player, uid: string)
	local data = PlayerDataService.get(player)
	if data and data.creatures[uid] then
		data.creatures[uid] = nil
		PlayerDataService.push(player, { "creatures" })
	end
	CreatureService.despawnModel(uid)
end

function CreatureService.spawnAll(player: Player)
	local data = PlayerDataService.get(player)
	if not data then
		return
	end
	for uid in data.creatures do
		CreatureService.spawnModel(player, uid)
	end
end

function CreatureService.despawnAll(player: Player)
	for uid, model in models do
		if model:GetAttribute("OwnerUserId") == player.UserId then
			CreatureService.despawnModel(uid)
		end
	end
end

-- Muenzen pro Sekunde aller Wesen eines Spielers
function CreatureService.totalIncome(player: Player): number
	local data = PlayerDataService.get(player)
	if not data then
		return 0
	end
	local total = 0
	for _, record in data.creatures do
		if record.slot then
			total += CreatureService.incomeOf(player, record)
		end
	end
	return total
end

function CreatureService.start()
	BaseService.Assigned:Connect(function(player)
		CreatureService.spawnAll(player)
	end)
	Players.PlayerRemoving:Connect(CreatureService.despawnAll)

	-- Einnahmen auszahlen
	task.spawn(function()
		local tick = Config.Economy.IncomeTick
		while true do
			task.wait(tick)
			for _, player in Players:GetPlayers() do
				local income = CreatureService.totalIncome(player)
				if income > 0 then
					PlayerDataService.addCoins(player, income * tick)
				end
			end
		end
	end)
end

return CreatureService
