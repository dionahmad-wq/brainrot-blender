--!strict
-- Verteilt die 8 Basen an die Spieler und setzt Spieler beim Spawnen in ihre Basis.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)

local World = script.Parent.Parent.World
local BaseBuilder = require(World.BaseBuilder)

local BaseService = {}

local bases: { Model } = {}
local owners: { [number]: Player } = {}
local baseOf: { [Player]: number } = {}

BaseService.Assigned = Signal.new() :: Signal.Signal<Player, number>

function BaseService.setBases(list: { Model })
	bases = list
end

function BaseService.getBaseIndex(player: Player): number?
	return baseOf[player]
end

function BaseService.getOwner(index: number): Player?
	return owners[index]
end

function BaseService.getBaseModel(index: number): Model?
	return bases[index]
end

function BaseService.getSlotCFrame(index: number, slot: number): CFrame
	return BaseBuilder.slotCFrame(index, slot)
end

-- Ist die Position innerhalb der Basis `index`? (mit etwas Rand)
function BaseService.isInsideBase(index: number, position: Vector3, margin: number?): boolean
	local origin = BaseBuilder.baseCFrame(index)
	local localPos = origin:PointToObjectSpace(position)
	local half = (bases[index] and (bases[index].PrimaryPart :: BasePart).Size.X / 2 or 20) + (margin or 0)
	return math.abs(localPos.X) <= half and math.abs(localPos.Z) <= half and localPos.Y > -5 and localPos.Y < 30
end

local function spawnAtBase(player: Player, character: Model)
	local index = baseOf[player]
	if not index then
		return
	end
	local base = bases[index]
	local spawnPoint = base and base:FindFirstChild("SpawnPoint")
	if not spawnPoint or not spawnPoint:IsA("BasePart") then
		return
	end
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root then
		return
	end
	task.wait() -- einen Frame warten, damit Roblox den Charakter fertig platziert hat
	if character.Parent then
		character:PivotTo(spawnPoint.CFrame * CFrame.new(0, 4, 0))
	end
end

local function assign(player: Player)
	for index = 1, #bases do
		if not owners[index] then
			owners[index] = player
			baseOf[player] = index
			local base = bases[index]
			base:SetAttribute("OwnerUserId", player.UserId)
			base:SetAttribute("OwnerName", player.DisplayName)
			player:SetAttribute("BaseIndex", index)
			Net.get("BaseAssigned"):FireClient(player, index)
			BaseService.Assigned:Fire(player, index)
			return
		end
	end
	warn("[BaseService] Keine freie Basis fuer", player.Name)
end

local function release(player: Player)
	local index = baseOf[player]
	if not index then
		return
	end
	owners[index] = nil
	baseOf[player] = nil
	local base = bases[index]
	if base then
		base:SetAttribute("OwnerUserId", 0)
		base:SetAttribute("OwnerName", "")
	end
end

local function onPlayerAdded(player: Player)
	assign(player)
	player.CharacterAdded:Connect(function(character)
		spawnAtBase(player, character)
	end)
	if player.Character then
		task.spawn(spawnAtBase, player, player.Character)
	end
end

function BaseService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(release)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return BaseService
