--!strict
-- Baut die komplette Karte per Code: Insel, Platz in der Mitte, Mixer, Laufband, Wege, Basen, Deko.
-- Bewusst wenige Parts, damit es auf schwachen Handys fluessig laeuft.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local BaseLayout = require(Shared.BaseLayout)
local Builder = require(script.Parent.Builder)
local BaseBuilder = require(script.Parent.BaseBuilder)

local MapBuilder = {}

local RGB = Color3.fromRGB
local GROUND = Config.Map.GroundY

local function setupLighting()
	Lighting.ClockTime = 14
	Lighting.Brightness = 2.5
	Lighting.Ambient = RGB(120, 120, 140)
	Lighting.OutdoorAmbient = RGB(160, 160, 175)
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 0.3
	if not Lighting:FindFirstChildOfClass("ColorCorrectionEffect") then
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Saturation = 0.25
		cc.Contrast = 0.05
		cc.Parent = Lighting
	end
end

local function buildGround(map: Folder)
	local radius = Config.Map.IslandRadius
	-- Insel (ein grosser Zylinder)
	local island = Builder.cylinder("Island", Vector3.new(0, GROUND - 10, 0), 10, radius * 2, RGB(110, 205, 90), map)
	island.Material = Enum.Material.Grass
	-- Sandrand
	local rim = Builder.cylinder(
		"IslandRim",
		Vector3.new(0, GROUND - 14, 0),
		10,
		radius * 2 + 12,
		RGB(250, 220, 150),
		map,
		Enum.Material.Sand
	)
	rim.CanCollide = true
	-- Platz in der Mitte
	Builder.cylinder(
		"Plaza",
		Vector3.new(0, GROUND - 0.6, 0),
		1,
		Config.Map.PlazaRadius * 2,
		RGB(255, 236, 200),
		map,
		Enum.Material.SmoothPlastic
	)
	-- Sicherheits-Spawn auf dem Platz (falls etwas schiefgeht)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "FallbackSpawn"
	spawn.Size = Vector3.new(6, 0.4, 6)
	spawn.CFrame = CFrame.new(0, GROUND + 0.6, -36)
	spawn.Anchored = true
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end
	spawn.Parent = map
end

local function buildMixer(map: Folder)
	-- Nur das Aussehen. Die Funktion kommt in Etappe b.
	local mixer = Instance.new("Model")
	mixer.Name = "Mixer"
	local base = Builder.cylinder("Base", Vector3.new(0, GROUND, 0), 6, 18, RGB(255, 70, 110), mixer)
	base.Material = Enum.Material.SmoothPlastic
	Builder.part({
		Name = "Button",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(3, 3, 3),
		CFrame = CFrame.new(0, GROUND + 3, -8.6),
		Color = RGB(255, 230, 60),
		Material = Enum.Material.Neon,
	}, mixer)
	local jar =
		Builder.cylinder("Jar", Vector3.new(0, GROUND + 6, 0), 14, 14, RGB(200, 240, 255), mixer, Enum.Material.Glass)
	jar.Transparency = 0.55
	jar.CanCollide = true
	Builder.cylinder("Lid", Vector3.new(0, GROUND + 20, 0), 1.6, 15, RGB(255, 70, 110), mixer)
	Builder.cylinder("Knob", Vector3.new(0, GROUND + 21.6, 0), 1.6, 4, RGB(255, 230, 60), mixer)
	-- Messer im Glas
	for i = 0, 1 do
		Builder.part({
			Name = "Blade" .. i,
			Size = Vector3.new(9, 0.3, 1.2),
			CFrame = CFrame.new(0, GROUND + 7, 0) * CFrame.Angles(0, math.rad(90 * i + 20), 0),
			Color = RGB(200, 205, 215),
			Material = Enum.Material.Metal,
			CanCollide = false,
		}, mixer)
	end
	mixer.PrimaryPart = base
	mixer.Parent = map
end

local function buildConveyor(map: Folder)
	local c = Config.Conveyor
	local length = c.EndX - c.StartX
	local model = Instance.new("Model")
	model.Name = "Conveyor"
	local top = GROUND + c.BeltHeight
	local centerX = (c.StartX + c.EndX) / 2
	-- Gestell
	Builder.part({
		Name = "Frame",
		Size = Vector3.new(length + 4, c.BeltHeight - 0.4, 6),
		CFrame = CFrame.new(centerX, GROUND + (c.BeltHeight - 0.4) / 2, c.Z),
		Color = RGB(70, 80, 110),
	}, model)
	-- Band
	local belt = Builder.part({
		Name = "Belt",
		Size = Vector3.new(length + 4, 0.4, 5),
		CFrame = CFrame.new(centerX, top - 0.2, c.Z),
		Color = RGB(40, 40, 50),
		Material = Enum.Material.Fabric,
	}, model)
	belt:SetAttribute("IsBelt", true)
	-- Tore an beiden Enden
	for _, x in { c.StartX - 2, c.EndX + 2 } do
		Builder.part({
			Name = "Gate",
			Size = Vector3.new(1.5, 8, 7),
			CFrame = CFrame.new(x, GROUND + 4, c.Z),
			Color = RGB(255, 200, 40),
		}, model)
		Builder.part({
			Name = "GateTop",
			Size = Vector3.new(4, 1.5, 7.5),
			CFrame = CFrame.new(x, GROUND + 8.5, c.Z),
			Color = RGB(255, 90, 90),
		}, model)
	end
	-- Schild ueber dem Band (Text setzt der Client)
	local sign = Builder.part({
		Name = "Sign",
		Size = Vector3.new(22, 4, 0.6),
		CFrame = CFrame.new(centerX, GROUND + 12, c.Z + 3.2) * CFrame.Angles(0, math.rad(180), 0),
		Color = RGB(255, 90, 90),
		CanCollide = false,
	}, model)
	sign:SetAttribute("SignKey", "conveyor.title")
	for _, x in { centerX - 9, centerX + 9 } do
		Builder.part({
			Name = "SignPost",
			Size = Vector3.new(0.8, 10, 0.8),
			CFrame = CFrame.new(x, GROUND + 5, c.Z + 3.2),
			Color = RGB(70, 60, 80),
			CanCollide = false,
		}, model)
	end
	model.PrimaryPart = belt
	model.Parent = map
end

local function buildPaths(map: Folder)
	local startRadius = Config.Map.PlazaRadius - 2
	local endRadius = Config.Map.BaseRadius - Config.Map.BaseSize / 2
	local length = endRadius - startRadius
	local mid = (startRadius + endRadius) / 2
	for index = 1, Config.Map.BaseCount do
		local placement = BaseLayout.base(index)
		local direction = Vector3.new(placement.x, 0, placement.z).Unit
		local position = direction * mid + Vector3.new(0, GROUND - 0.4, 0)
		Builder.part({
			Name = "Path" .. index,
			Size = Vector3.new(10, 1, length),
			CFrame = CFrame.new(position) * CFrame.Angles(0, placement.yaw, 0),
			Color = RGB(255, 236, 200),
		}, map)
	end
end

local function buildDecoration(map: Folder)
	local deco = Builder.folder("Decoration", map)
	local leafColors = { RGB(255, 120, 200), RGB(120, 220, 120), RGB(255, 200, 70), RGB(120, 200, 255) }
	-- Baeume zwischen den Basen
	for i = 0, 7 do
		local angle = math.rad(i * 45)
		local r = Config.Map.BaseRadius + 8
		local position = Vector3.new(math.cos(angle) * r, GROUND, math.sin(angle) * r)
		local trunk = Builder.cylinder("Trunk", position, 8, 2, RGB(140, 95, 60), deco)
		trunk.CanCollide = true
		Builder.part({
			Name = "Leaves",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(9, 9, 9),
			CFrame = CFrame.new(position + Vector3.new(0, 10, 0)),
			Color = leafColors[(i % #leafColors) + 1],
			CanCollide = false,
		}, deco)
	end
	-- Ein paar riesige Gurken am Rand (weil warum nicht)
	for i = 0, 2 do
		local angle = math.rad(60 + i * 120)
		local r = Config.Map.IslandRadius - 14
		local position = Vector3.new(math.cos(angle) * r, GROUND, math.sin(angle) * r)
		Builder.cylinder("GiantPickle", position, 18, 6, RGB(96, 178, 64), deco)
		Builder.part({
			Name = "GiantPickleTop",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(6, 6, 6),
			CFrame = CFrame.new(position + Vector3.new(0, 18, 0)),
			Color = RGB(96, 178, 64),
		}, deco)
	end
end

-- Baut alles und gibt die Basen zurueck (Index -> Model).
function MapBuilder.build(): { Model }
	setupLighting()
	local old = Workspace:FindFirstChild("Map")
	if old then
		old:Destroy()
	end
	local map = Builder.folder("Map", Workspace)
	buildGround(map)
	buildMixer(map)
	buildConveyor(map)
	buildPaths(map)
	buildDecoration(map)

	local basesFolder = Builder.folder("Bases", Workspace)
	local bases = {}
	for index = 1, Config.Map.BaseCount do
		bases[index] = BaseBuilder.build(index, basesFolder)
	end
	return bases
end

return MapBuilder
