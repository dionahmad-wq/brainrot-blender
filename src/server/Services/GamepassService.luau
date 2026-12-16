--!strict
-- Gamepaesse mit festen Preisen (VIP-Optik, +4 Stellplaetze, 2x Muenzen, Radio).
-- Besitz wird beim Beitreten und nach einem Kauf geprueft und als Attribut am Spieler gespeichert.
-- Die IDs stehen in Config.Gamepasses (0 = noch nicht eingerichtet).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)

local CreatureService = require(script.Parent.CreatureService)

local GamepassService = {}

-- Pass-Name -> Attribut am Spieler
local ATTRIBUTES: { [string]: string } = {
	VIP = "VipPass",
	ExtraSlots = "SlotPass",
	DoubleCoins = "CoinPass",
	Radio = "RadioPass",
}

local function owns(player: Player, passId: number): boolean
	if passId <= 0 then
		return false
	end
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
		end)
		if ok then
			return result == true
		end
		task.wait(attempt)
	end
	return false
end

local function applyVip(player: Player)
	if player:GetAttribute("VipPass") ~= true then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local head = character and character:FindFirstChild("Head")
	if not root or not head or root:FindFirstChild("VipSparkles") then
		return
	end
	local sparkles = Instance.new("Sparkles")
	sparkles.Name = "VipSparkles"
	sparkles.SparkleColor = Color3.fromRGB(255, 210, 60)
	sparkles.Parent = root
	local tag = Instance.new("BillboardGui")
	tag.Name = "VipTag"
	tag.Size = UDim2.fromScale(3, 1)
	tag.StudsOffset = Vector3.new(0, 2.6, 0)
	tag.LightInfluence = 0
	tag.MaxDistance = 80
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 210, 60)
	label.TextStrokeTransparency = 0
	label.Text = "VIP"
	label.Parent = tag
	tag.Parent = head
end

local function refresh(player: Player)
	for name, attribute in ATTRIBUTES do
		local id = (Config.Gamepasses :: any)[name] :: number
		local has = owns(player, id)
		if player:GetAttribute(attribute) ~= has then
			player:SetAttribute(attribute, has)
			if attribute == "SlotPass" then
				CreatureService.spawnAll(player)
			end
		end
	end
	applyVip(player)
end

function GamepassService.start()
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function()
			task.wait(1)
			applyVip(player)
		end)
		refresh(player)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(refresh, player)
	end
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, _passId, purchased)
		if purchased then
			task.spawn(refresh, player)
		end
	end)
end

return GamepassService
