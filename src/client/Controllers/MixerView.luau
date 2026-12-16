--!strict
-- Die Mixer-Show fuer alle Spieler: Zutaten fliegen ins Glas, der Mixer wackelt,
-- ein bunter Smoothie steigt hoch, dann macht es PLOPP.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local IngredientArt = require(Shared.IngredientArt)
local Net = require(Shared.Net)

local Effects = require(script.Parent.Effects)

local MixerView = {}

type Original = { part: BasePart, cframe: CFrame }

local mixer: Model? = nil
local originals: { Original } = {}
local blades: { Original } = {}
local active = 0
local folder = Instance.new("Folder")
folder.Name = "MixerFx"
folder.Parent = Workspace

local function jarTop(): Vector3
	return Vector3.new(Config.Mixer.X, Config.Map.GroundY + 24, Config.Mixer.Z)
end

local function flyIn(id: string, from: Vector3, delayTime: number)
	task.delay(delayTime, function()
		local model = IngredientArt.build(id, 1.2)
		model:PivotTo(CFrame.new(from))
		model.Parent = folder
		local value = Instance.new("CFrameValue")
		value.Value = CFrame.new(from)
		value.Changed:Connect(function(cf)
			model:PivotTo(cf)
		end)
		local target = CFrame.new(Vector3.new(Config.Mixer.X, Config.Map.GroundY + 9, Config.Mixer.Z))
			* CFrame.Angles(math.rad(200), math.rad(90), 0)
		local tween = TweenService:Create(
			value,
			TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.In),
			{ Value = target }
		)
		tween:Play()
		tween.Completed:Once(function()
			Effects.poof(target.Position + Vector3.new(0, 3, 0), nil, 6)
			Effects.sound("Plop", 0.5, 0.9)
			model:Destroy()
			value:Destroy()
		end)
	end)
end

local function smoothie(colorA: Color3, colorB: Color3)
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = colorA:Lerp(colorB, 0.5)
	part.Transparency = 0.15
	local bottom = Config.Map.GroundY + 6.2
	local function place(height: number)
		part.Size = Vector3.new(height, 12.5, 12.5)
		part.CFrame = CFrame.new(Config.Mixer.X, bottom + height / 2, Config.Mixer.Z)
			* CFrame.Angles(0, 0, math.rad(90))
	end
	place(0.2)
	part.Parent = folder
	local height = Instance.new("NumberValue")
	height.Value = 0.2
	height.Changed:Connect(place)
	local fill = TweenService:Create(
		height,
		TweenInfo.new(Config.Mixer.Duration - 0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Value = 12 }
	)
	fill:Play()
	-- Farbe blubbert zwischen beiden Zutaten hin und her
	local start = os.clock()
	local connection = RunService.Heartbeat:Connect(function()
		local t = os.clock() - start
		part.Color = colorA:Lerp(colorB, (math.sin(t * 8) + 1) / 2)
	end)
	task.delay(Config.Mixer.Duration, function()
		connection:Disconnect()
		Effects.poof(jarTop(), part.Color, 14)
		part:Destroy()
		height:Destroy()
	end)
end

local function mainColor(id: string): Color3
	local art = IngredientArt.Specs[id]
	return if art and art.parts[1] then art.parts[1].color else Color3.new(1, 1, 1)
end

local function onMixFx(_userId: any, a: any, b: any)
	if type(a) ~= "string" or type(b) ~= "string" or not IngredientArt.Specs[a] or not IngredientArt.Specs[b] then
		return
	end
	local top = jarTop()
	flyIn(a, top + Vector3.new(-12, 10, 0), 0)
	flyIn(b, top + Vector3.new(12, 10, 0), 0.25)
	task.delay(0.9, function()
		smoothie(mainColor(a), mainColor(b))
	end)
	active += 1
	task.delay(Config.Mixer.Duration + 0.2, function()
		active -= 1
		if active <= 0 then
			active = 0
			for _, original in originals do
				original.part.CFrame = original.cframe
			end
			for _, original in blades do
				original.part.CFrame = original.cframe
			end
		end
	end)
end

function MixerView.init()
	task.spawn(function()
		local map = Workspace:WaitForChild("Map")
		local found = map:WaitForChild("Mixer", 30)
		if not found or not found:IsA("Model") then
			return
		end
		mixer = found
		for _, child in found:GetChildren() do
			if child:IsA("BasePart") then
				if string.sub(child.Name, 1, 5) == "Blade" then
					table.insert(blades, { part = child, cframe = child.CFrame })
				elseif child.Name ~= "Base" then
					table.insert(originals, { part = child, cframe = child.CFrame })
				end
			end
		end
	end)

	Net.get("MixFx").OnClientEvent:Connect(onMixFx)

	-- Wackeln und Messer drehen, solange irgendwer mixt (nur lokal, kostet kein Netz)
	RunService.RenderStepped:Connect(function()
		if active <= 0 or not mixer then
			return
		end
		local t = os.clock()
		local shake = CFrame.new(math.sin(t * 40) * 0.25, 0, math.cos(t * 33) * 0.25)
			* CFrame.Angles(0, 0, math.sin(t * 25) * 0.03)
		for _, original in originals do
			original.part.CFrame = shake * original.cframe
		end
		for _, original in blades do
			original.part.CFrame = original.cframe * CFrame.Angles(0, t * 25, 0)
		end
	end)
end

return MixerView
