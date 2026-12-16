--!strict
-- Schilder in der Welt (Basen, Laufband) bekommen ihren Text auf dem Client,
-- damit jeder Spieler seine eigene Sprache sieht.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local ClientState = require(script.Parent.Parent.ClientState)
local Theme = require(script.Parent.Parent.UI.Theme)
local Ui = require(script.Parent.Parent.UI.Ui)

local WorldSigns = {}

type SignEntry = { labels: { TextLabel }, getText: () -> string }
local entries: { SignEntry } = {}
local playerGui: Instance

local function makeSign(part: BasePart, getText: () -> string): SignEntry
	local labels = {}
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local surface = Ui.new("SurfaceGui", {
			Adornee = part,
			Face = face,
			SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
			PixelsPerStud = 30,
			LightInfluence = 0,
			MaxDistance = 200,
			Parent = playerGui,
		})
		local label = Ui.label({
			Size = UDim2.fromScale(0.94, 0.8),
			Position = UDim2.fromScale(0.03, 0.1),
			Parent = surface,
		})
		table.insert(labels, label)
	end
	local entry = { labels = labels, getText = getText }
	table.insert(entries, entry)
	return entry
end

local function refresh(entry: SignEntry)
	local text = entry.getText()
	for _, label in entry.labels do
		label.Text = text
	end
end

local function refreshAll()
	for _, entry in entries do
		refresh(entry)
	end
end

local function setupBase(base: Model)
	local sign = base:WaitForChild("Sign", 10)
	if not sign or not sign:IsA("BasePart") then
		return
	end
	local entry = makeSign(sign, function()
		local ownerId = base:GetAttribute("OwnerUserId")
		local ownerName = base:GetAttribute("OwnerName")
		if ownerId == Players.LocalPlayer.UserId then
			return ClientState.text("base.yours")
		elseif type(ownerName) == "string" and ownerName ~= "" then
			return ClientState.text("base.owner", { name = ownerName })
		end
		return ClientState.text("base.free")
	end)
	base:GetAttributeChangedSignal("OwnerName"):Connect(function()
		refresh(entry)
	end)
	refresh(entry)
	-- Eigene Basis leuchtet
	base:GetAttributeChangedSignal("OwnerUserId"):Connect(function()
		for _, label in entry.labels do
			label.TextColor3 = if base:GetAttribute("OwnerUserId") == Players.LocalPlayer.UserId
				then Theme.Colors.Coin
				else Theme.Colors.Text
		end
		refresh(entry)
	end)
end

function WorldSigns.init()
	playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local bases = Workspace:WaitForChild("Bases")
	for _, base in bases:GetChildren() do
		if base:IsA("Model") then
			task.spawn(setupBase, base)
		end
	end
	bases.ChildAdded:Connect(function(base)
		if base:IsA("Model") then
			setupBase(base)
		end
	end)
	-- Schilder mit festem Text (Attribut SignKey)
	local map = Workspace:WaitForChild("Map")
	for _, descendant in map:GetDescendants() do
		local key = descendant:GetAttribute("SignKey")
		if descendant:IsA("BasePart") and type(key) == "string" then
			refresh(makeSign(descendant, function()
				return ClientState.text(key)
			end))
		end
	end
	-- Schilder, die spaeter dazukommen (z. B. die Bestenliste)
	map.DescendantAdded:Connect(function(descendant)
		local key = descendant:GetAttribute("SignKey")
		if descendant:IsA("BasePart") and type(key) == "string" then
			refresh(makeSign(descendant, function()
				return ClientState.text(key)
			end))
		end
	end)
	ClientState.LanguageChanged:Connect(refreshAll)
end

return WorldSigns
