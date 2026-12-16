--!strict
-- Alles, was der Client an den Wesen in den Basen macht:
-- Namensschild in der eigenen Sprache, Verkaufen nur bei eigenen Wesen, Wackeln,
-- Regenbogen-Farben und "+$" ueber den eigenen Wesen. Nur fuer Wesen in der Naehe (spart Leistung).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CreatureArt = require(Shared.CreatureArt)
local Creatures = require(Shared.Creatures)
local Format = require(Shared.Format)

local ClientState = require(script.Parent.Parent.ClientState)
local Theme = require(script.Parent.Parent.UI.Theme)
local Ui = require(script.Parent.Parent.UI.Ui)

local CreatureView = {}

type Entry = {
	model: Model,
	root: BasePart,
	phase: number,
	rainbow: { BasePart },
	tag: BillboardGui,
	rarityLabel: TextLabel,
	incomeLabel: TextLabel,
	prompt: ProximityPrompt?,
	stealPrompt: ProximityPrompt?,
}

local WOBBLE_DISTANCE = 110
local entries: { [Model]: Entry } = {}

local function formatIncome(value: number): string
	if value < 10 then
		return "$" .. string.format("%.1f", value) .. "/s"
	end
	return "$" .. Format.short(value) .. "/s"
end

local function isMine(model: Model): boolean
	return model:GetAttribute("OwnerUserId") == Players.LocalPlayer.UserId
end

local function updateTexts(entry: Entry)
	local model = entry.model
	local rarity = model:GetAttribute("Rarity")
	local mutation = model:GetAttribute("Mutation")
	local text = ClientState.text("rarity." .. tostring(rarity))
	if type(mutation) == "string" and mutation ~= "" then
		text = ClientState.text("mutation." .. mutation) .. " · " .. text
	end
	entry.rarityLabel.Text = text
	local income = model:GetAttribute("Income")
	entry.incomeLabel.Text = if type(income) == "number" then formatIncome(income) else ""
	local prompt = entry.prompt
	if prompt then
		prompt.ActionText = ClientState.text("creature.sell")
		local kind = model:GetAttribute("Kind")
		if type(kind) == "string" and type(rarity) == "string" then
			local m = if type(mutation) == "string" and mutation ~= "" then mutation else nil
			prompt.ObjectText = "$" .. Format.short(Creatures.sellValue(kind, rarity, m))
		end
		-- Verkaufen nur bei eigenen Wesen anzeigen (der Server prueft das sowieso)
		prompt.Enabled = isMine(model) and not model:GetAttribute("Carried")
	end
	if entry.stealPrompt then
		entry.stealPrompt.ActionText = ClientState.text("creature.steal")
		entry.stealPrompt.ObjectText = ""
	end
end

-- Darf ich dieses Wesen gerade klauen? (nur Anzeige, der Server prueft selbst)
local function canSteal(model: Model): boolean
	if isMine(model) or model:GetAttribute("Carried") then
		return false
	end
	local ownerId = model:GetAttribute("OwnerUserId")
	local owner = if type(ownerId) == "number" then Players:GetPlayerByUserId(ownerId) else nil
	if not owner then
		return false
	end
	local t = Workspace:GetServerTimeNow()
	local protectedUntil = owner:GetAttribute("ProtectedUntil")
	if type(protectedUntil) == "number" and protectedUntil > t then
		return false
	end
	local baseIndex = owner:GetAttribute("BaseIndex")
	local bases = Workspace:FindFirstChild("Bases")
	local base = if bases and type(baseIndex) == "number" then bases:FindFirstChild("Base" .. baseIndex) else nil
	local shieldUntil = base and base:GetAttribute("ShieldUntil")
	if type(shieldUntil) == "number" and shieldUntil > t then
		return false
	end
	return true
end

local function addEntry(model: Model)
	if entries[model] then
		return
	end
	local root = model:WaitForChild("Root", 10)
	if not root or not root:IsA("BasePart") or not model.Parent then
		return
	end
	local kindKey = model:GetAttribute("Kind")
	local kind = if type(kindKey) == "string" then Creatures.getKind(kindKey) else nil
	local rarity = model:GetAttribute("Rarity")
	local height = (model:GetAttribute("Height") :: number?) or 6

	local tag = Ui.new("BillboardGui", {
		Name = "Tag",
		Size = UDim2.fromScale(8, 2.6),
		StudsOffset = Vector3.new(0, height + 1.8, 0),
		LightInfluence = 0,
		MaxDistance = 70,
		Parent = root,
	})
	Ui.label({
		Text = if kind then kind.name else "?",
		Size = UDim2.fromScale(1, 0.42),
		Parent = tag,
	})
	local rarityLabel = Ui.label({
		Text = "",
		Position = UDim2.fromScale(0, 0.42),
		Size = UDim2.fromScale(1, 0.3),
		TextColor3 = CreatureArt.rarityColor(if type(rarity) == "string" then rarity else "Normal"),
		Parent = tag,
	})
	local incomeLabel = Ui.label({
		Text = "",
		Position = UDim2.fromScale(0, 0.72),
		Size = UDim2.fromScale(1, 0.28),
		TextColor3 = Theme.Colors.Good,
		Parent = tag,
	})

	local rainbow = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part:GetAttribute("RainbowIndex") then
			table.insert(rainbow, part)
		end
	end

	local entry: Entry = {
		model = model,
		root = root,
		phase = math.random() * 10,
		rainbow = rainbow,
		tag = tag,
		rarityLabel = rarityLabel,
		incomeLabel = incomeLabel,
		prompt = root:FindFirstChild("SellPrompt") :: ProximityPrompt?,
		stealPrompt = root:FindFirstChild("StealPrompt") :: ProximityPrompt?,
	}
	entries[model] = entry
	updateTexts(entry)
	model:GetAttributeChangedSignal("Income"):Connect(function()
		updateTexts(entry)
	end)
	model:GetAttributeChangedSignal("OwnerUserId"):Connect(function()
		updateTexts(entry)
	end)

	-- Erscheinen mit kleinem Hopser
	local home = model:GetAttribute("Home")
	if typeof(home) == "CFrame" then
		root.CFrame = home * CFrame.new(0, 6, 0)
	end
end

local function removeEntry(model: Model)
	entries[model] = nil
end

-- Schwebendes "+$x" ueber eigenen Wesen (alle paar Sekunden, nur in der Naehe)
local function floatIncome(entry: Entry)
	local income = entry.model:GetAttribute("Income")
	if type(income) ~= "number" then
		return
	end
	local height = (entry.model:GetAttribute("Height") :: number?) or 6
	local billboard = Ui.new("BillboardGui", {
		Size = UDim2.fromScale(4, 1.2),
		StudsOffset = Vector3.new(0, height * 0.6, 0),
		LightInfluence = 0,
		MaxDistance = 45,
		Parent = entry.root,
	})
	local label = Ui.label({
		Text = "+$" .. (if income < 10 then string.format("%.1f", income * 3) else Format.short(income * 3)),
		TextColor3 = Theme.Colors.Coin,
		Size = UDim2.fromScale(1, 1),
		Parent = billboard,
	})
	local tween = TweenService:Create(
		billboard,
		TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ StudsOffset = Vector3.new(0, height + 0.5, 0) }
	)
	TweenService:Create(label, TweenInfo.new(1.2), { TextTransparency = 1 }):Play()
	tween:Play()
	tween.Completed:Once(function()
		billboard:Destroy()
	end)
end

function CreatureView.init()
	local folder = Workspace:WaitForChild("Creatures")
	for _, child in folder:GetChildren() do
		if child:IsA("Model") then
			task.spawn(addEntry, child)
		end
	end
	folder.ChildAdded:Connect(function(child)
		if child:IsA("Model") then
			addEntry(child)
		end
	end)
	folder.ChildRemoved:Connect(function(child)
		if child:IsA("Model") then
			removeEntry(child)
		end
	end)
	ClientState.LanguageChanged:Connect(function()
		for _, entry in entries do
			updateTexts(entry)
		end
	end)

	-- Klau-/Verkaufen-Knoepfe regelmaessig aktualisieren (Schild, Schutz, Tragen)
	task.spawn(function()
		while true do
			task.wait(0.5)
			for model, entry in entries do
				if entry.stealPrompt then
					entry.stealPrompt.Enabled = canSteal(model)
				end
				if entry.prompt then
					entry.prompt.Enabled = isMine(model) and not model:GetAttribute("Carried")
				end
			end
		end
	end)

	local lastFloat = 0
	local lastRainbow = 0
	RunService.RenderStepped:Connect(function(dt)
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local camPos = camera.CFrame.Position
		local t = os.clock()
		local doFloat = t - lastFloat > 3
		local doRainbow = t - lastRainbow > 0.1
		if doFloat then
			lastFloat = t
		end
		if doRainbow then
			lastRainbow = t
		end
		for model, entry in entries do
			if not model.Parent then
				entries[model] = nil
				continue
			end
			local home = model:GetAttribute("Home")
			if typeof(home) ~= "CFrame" or model:GetAttribute("Carried") then
				continue
			end
			local distance = (home.Position - camPos).Magnitude
			if distance < WOBBLE_DISTANCE then
				-- Landen nach dem Erscheinen, danach Wackeln
				local current = entry.root.CFrame
				local wobble = home
					* CFrame.new(0, math.abs(math.sin(t * 3 + entry.phase)) * 0.35, 0)
					* CFrame.Angles(0, math.sin(t * 1.3 + entry.phase) * 0.15, math.sin(t * 6 + entry.phase) * 0.07)
				if (current.Position - wobble.Position).Magnitude > 1 then
					entry.root.CFrame = current:Lerp(wobble, math.min(1, dt * 10))
				else
					entry.root.CFrame = wobble
				end
				if doRainbow then
					for _, part in entry.rainbow do
						local offset = part:GetAttribute("RainbowIndex") :: number
						part.Color = Color3.fromHSV((offset + t * 0.25) % 1, 0.75, 1)
					end
				end
				if doFloat and distance < 45 and isMine(model) then
					floatIncome(entry)
				end
			end
		end
	end)
end

return CreatureView
