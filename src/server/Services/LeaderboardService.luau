--!strict
-- Bestenliste: Wer hat insgesamt am meisten Muenzen verdient? (OrderedDataStore, alle 2 Minuten)
-- Die Tafel steht auf dem Platz; die Ueberschrift setzt der Client in seiner Sprache.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Format = require(Shared.Format)

local PlayerDataService = require(script.Parent.PlayerDataService)

local LeaderboardService = {}

local rows: { { TextLabel } } = {}

local function addFace(board: BasePart, face: Enum.NormalId)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 25
	gui.LightInfluence = 0
	gui.Parent = board
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = gui
	for i = 1, Config.Leaderboard.Size do
		local label = Instance.new("TextLabel")
		label.LayoutOrder = i
		label.Size = UDim2.fromScale(1, 1 / Config.Leaderboard.Size)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = if i == 1 then Color3.fromRGB(255, 215, 0) else Color3.new(1, 1, 1)
		label.Text = ""
		label.Parent = gui
		rows[i] = rows[i] or {}
		table.insert(rows[i], label)
	end
end

local function buildBoard()
	local map = Workspace:WaitForChild("Map")
	local position = Vector3.new(-26, Config.Map.GroundY + 9.5, -38)
	local facing = CFrame.lookAt(position, Vector3.new(0, position.Y, 0))
	local board = Instance.new("Part")
	board.Name = "Leaderboard"
	board.Size = Vector3.new(16, 18, 1)
	board.CFrame = facing
	board.Color = Color3.fromRGB(40, 30, 80)
	board.Anchored = true
	board.CastShadow = false
	board.Parent = map
	local title = Instance.new("Part")
	title.Name = "LeaderboardTitle"
	title.Size = Vector3.new(16, 3, 1.2)
	title.CFrame = facing * CFrame.new(0, 10.5, 0)
	title.Color = Color3.fromRGB(255, 90, 160)
	title.Anchored = true
	title.CastShadow = false
	title:SetAttribute("SignKey", "board.title")
	title.Parent = map
	addFace(board, Enum.NormalId.Front)
	addFace(board, Enum.NormalId.Back)
end

local function refresh(store: OrderedDataStore)
	for _, player in Players:GetPlayers() do
		local data = PlayerDataService.get(player)
		if data and PlayerDataService.canSave(player) and data.totalEarned > 0 then
			pcall(function()
				store:SetAsync(tostring(player.UserId), math.floor(data.totalEarned))
			end)
		end
	end
	local ok, pages = pcall(function()
		return store:GetSortedAsync(false, Config.Leaderboard.Size)
	end)
	if not ok or not pages then
		return
	end
	local entries = (pages :: DataStorePages):GetCurrentPage()
	for i = 1, Config.Leaderboard.Size do
		local entry = entries[i]
		local text = ""
		if entry then
			local userId = tonumber(entry.key)
			local name = "?"
			if userId then
				local nameOk, result = pcall(function()
					return Players:GetNameFromUserIdAsync(userId)
				end)
				if nameOk then
					name = result
				end
			end
			text = string.format("%d. %s  $%s", i, name, Format.short(entry.value))
		end
		for _, label in rows[i] or {} do
			label.Text = text
		end
	end
end

function LeaderboardService.start()
	buildBoard()
	local ok, store = pcall(function()
		return DataStoreService:GetOrderedDataStore(Config.Leaderboard.StoreName)
	end)
	if not ok then
		warn("[LeaderboardService] nicht verfuegbar:", store)
		return
	end
	task.spawn(function()
		task.wait(10)
		while true do
			refresh(store)
			task.wait(Config.Leaderboard.RefreshInterval)
		end
	end)
end

return LeaderboardService
