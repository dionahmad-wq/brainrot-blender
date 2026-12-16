--!strict
-- Alle 5 Minuten ein Event fuer den ganzen Server:
-- Gurkenregen, Alles-ist-riesig, Mond-Schwerkraft oder Doppelte Muenzen.
-- Der Status steht in Workspace-Attributen ("EventId", "EventEndsAt"), damit jeder Client ihn sieht.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Rewards = require(Shared.Rewards)

local CreatureService = require(script.Parent.CreatureService)
local PlayerDataService = require(script.Parent.PlayerDataService)

local EventService = {}

local NORMAL_GRAVITY = 196.2
local random = Random.new()
local current: string? = nil
local pickleFolder: Folder

local function scaleCharacter(character: Model, scale: number)
	pcall(function()
		character:ScaleTo(scale)
	end)
end

local function spawnPickle()
	if #pickleFolder:GetChildren() >= Config.Events.PickleRainMax then
		return
	end
	local angle = random:NextNumber() * math.pi * 2
	local radius = math.sqrt(random:NextNumber()) * (Config.Map.IslandRadius - 15)
	local pickle = Instance.new("Part")
	pickle.Name = "RainPickle"
	pickle.Shape = Enum.PartType.Cylinder
	pickle.Size = Vector3.new(3, 1.5, 1.5)
	pickle.Color = Color3.fromRGB(96, 178, 64)
	pickle.Material = Enum.Material.SmoothPlastic
	pickle.CastShadow = false
	pickle.CFrame = CFrame.new(math.cos(angle) * radius, 90, math.sin(angle) * radius)
		* CFrame.Angles(random:NextNumber() * 6, random:NextNumber() * 6, 0)
	local taken = false
	pickle.Touched:Connect(function(hit)
		if taken then
			return
		end
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		if not player then
			return
		end
		taken = true
		local reward = math.max(
			Config.Events.PickleRewardMin,
			math.floor(CreatureService.totalIncome(player) * Config.Events.PickleRewardSeconds)
		)
		PlayerDataService.addCoins(player, reward)
		pickle:Destroy()
	end)
	pickle.Parent = pickleFolder
	task.delay(15, function()
		if pickle.Parent then
			pickle:Destroy()
		end
	end)
end

local function startEvent(id: string)
	current = id
	Workspace:SetAttribute("EventId", id)
	Workspace:SetAttribute("EventEndsAt", Workspace:GetServerTimeNow() + Config.Events.Duration)
	Net.get("Announce"):FireAllClients("event." .. id, {})
	if id == "MoonGravity" then
		Workspace.Gravity = NORMAL_GRAVITY * Config.Events.MoonGravityFactor
	elseif id == "Giant" then
		for _, player in Players:GetPlayers() do
			if player.Character then
				scaleCharacter(player.Character, Config.Events.GiantScale)
			end
		end
	elseif id == "PickleRain" then
		task.spawn(function()
			while current == "PickleRain" do
				spawnPickle()
				task.wait(Config.Events.PickleRainInterval)
			end
		end)
	end
end

local function stopEvent()
	local id = current
	current = nil
	Workspace:SetAttribute("EventId", "")
	Workspace:SetAttribute("EventEndsAt", 0)
	if id == "MoonGravity" then
		Workspace.Gravity = NORMAL_GRAVITY
	elseif id == "Giant" then
		for _, player in Players:GetPlayers() do
			if player.Character then
				scaleCharacter(player.Character, 1)
			end
		end
	end
end

function EventService.start()
	pickleFolder = Instance.new("Folder")
	pickleFolder.Name = "EventPickles"
	pickleFolder.Parent = Workspace
	Workspace:SetAttribute("EventId", "")
	Workspace:SetAttribute("EventEndsAt", 0)
	Workspace:SetAttribute("NextEventAt", Workspace:GetServerTimeNow() + Config.Events.Interval)

	-- Wer waehrend "Alles-ist-riesig" (neu) spawnt, wird auch riesig
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function(character)
			if current == "Giant" then
				task.wait(0.5)
				scaleCharacter(character, Config.Events.GiantScale)
			end
		end)
	end)

	task.spawn(function()
		local previous: string? = nil
		while true do
			task.wait(Config.Events.Interval)
			local id = Rewards.nextEvent(previous, random:NextNumber())
			previous = id
			startEvent(id)
			task.wait(Config.Events.Duration)
			stopEvent()
			Workspace:SetAttribute("NextEventAt", Workspace:GetServerTimeNow() + Config.Events.Interval)
		end
	end)
end

return EventService
