--!strict
-- Startpunkt des Servers. Reihenfolge ist wichtig: erst Remotes und Karte, dann Dienste.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)

Net.setupServer()

local MapBuilder = require(script.Parent.World.MapBuilder)
local Services = script.Parent.Services
local PlayerDataService = require(Services.PlayerDataService)
local BaseService = require(Services.BaseService)
local ConveyorService = require(Services.ConveyorService)
local CreatureService = require(Services.CreatureService)
local MixerService = require(Services.MixerService)
local ShieldService = require(Services.ShieldService)
local StealService = require(Services.StealService)
local RewardService = require(Services.RewardService)
local EventService = require(Services.EventService)
local LeaderboardService = require(Services.LeaderboardService)
local ShopService = require(Services.ShopService)
local GamepassService = require(Services.GamepassService)
local Guard = require(Services.Guard)

local bases = MapBuilder.build()
BaseService.setBases(bases)

PlayerDataService.start()
BaseService.start()
ConveyorService.start()
CreatureService.start()
MixerService.start()
StealService.start()
ShieldService.start()
RewardService.start()
EventService.start()
task.spawn(LeaderboardService.start)
ShopService.start()
GamepassService.start()

-- Der Client meldet sich, sobald er bereit ist. Dann bekommt er alle Daten.
Guard.connect("RequestSync", function(player: Player)
	PlayerDataService.push(player)
	ConveyorService.sync(player)
	local baseIndex = BaseService.getBaseIndex(player)
	if baseIndex then
		Net.get("BaseAssigned"):FireClient(player, baseIndex)
	end
end)

print("[BrainrotBlender] Server gestartet")
