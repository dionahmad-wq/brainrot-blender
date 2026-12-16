--!strict
-- Baut eine Spieler-Basis aus wenigen Parts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local BaseLayout = require(Shared.BaseLayout)
local Builder = require(script.Parent.Builder)

local BaseBuilder = {}

-- Knallige Farbe pro Basis
BaseBuilder.Colors = {
	Color3.fromRGB(255, 92, 92),
	Color3.fromRGB(255, 165, 40),
	Color3.fromRGB(255, 225, 50),
	Color3.fromRGB(90, 210, 90),
	Color3.fromRGB(60, 200, 230),
	Color3.fromRGB(80, 120, 255),
	Color3.fromRGB(170, 90, 255),
	Color3.fromRGB(255, 100, 200),
}

local FLOOR_TOP = Config.Map.GroundY + 0.6

-- Weltlage (CFrame) der Basismitte auf Bodenhoehe. Lokales -Z zeigt zur Kartenmitte.
function BaseBuilder.baseCFrame(index: number): CFrame
	local placement = BaseLayout.base(index)
	return CFrame.new(placement.x, FLOOR_TOP, placement.z) * CFrame.Angles(0, placement.yaw, 0)
end

function BaseBuilder.slotCFrame(index: number, slot: number): CFrame
	local x, z = BaseLayout.slotLocal(slot)
	return BaseBuilder.baseCFrame(index) * CFrame.new(x, 0.25, z)
end

function BaseBuilder.build(index: number, parent: Instance): Model
	local size = Config.Map.BaseSize
	local color = BaseBuilder.Colors[index]
	local floorColor = color:Lerp(Color3.new(1, 1, 1), 0.55)
	local origin = BaseBuilder.baseCFrame(index)

	local model = Instance.new("Model")
	model.Name = "Base" .. index
	model:SetAttribute("BaseIndex", index)
	model:SetAttribute("OwnerUserId", 0)
	model:SetAttribute("OwnerName", "")

	local floor = Builder.part({
		Name = "Floor",
		Size = Vector3.new(size, 1, size),
		CFrame = origin * CFrame.new(0, -0.5, 0),
		Color = floorColor,
	}, model)
	model.PrimaryPart = floor

	-- Rand (hinten und an den Seiten), vorne bleibt ein Eingang offen
	local rimHeight = 2
	local rimThickness = 1.2
	local half = size / 2
	local rims: { { size: Vector3, cf: CFrame } } = {
		{
			size = Vector3.new(size, rimHeight, rimThickness),
			cf = CFrame.new(0, rimHeight / 2, half - rimThickness / 2),
		},
		{
			size = Vector3.new(rimThickness, rimHeight, size),
			cf = CFrame.new(-half + rimThickness / 2, rimHeight / 2, 0),
		},
		{
			size = Vector3.new(rimThickness, rimHeight, size),
			cf = CFrame.new(half - rimThickness / 2, rimHeight / 2, 0),
		},
		{
			size = Vector3.new(size * 0.3, rimHeight, rimThickness),
			cf = CFrame.new(-half + size * 0.15, rimHeight / 2, -half + 0.6),
		},
		{
			size = Vector3.new(size * 0.3, rimHeight, rimThickness),
			cf = CFrame.new(half - size * 0.15, rimHeight / 2, -half + 0.6),
		},
	}
	for i, rim in rims do
		Builder.part({
			Name = "Rim" .. i,
			Size = rim.size,
			CFrame = origin * rim.cf,
			Color = color,
		}, model)
	end

	-- Schild mit dem Namen des Besitzers (Text setzt der Client in seiner Sprache)
	local signPost = Builder.part({
		Name = "SignPost",
		Size = Vector3.new(1, 10, 1),
		CFrame = origin * CFrame.new(-half + 6, 5, -half + 0.6),
		Color = Color3.fromRGB(70, 60, 80),
	}, model)
	signPost.CanCollide = false
	local sign = Builder.part({
		Name = "Sign",
		Size = Vector3.new(14, 4, 0.6),
		CFrame = origin * CFrame.new(-half + 6, 10, -half + 0.2),
		Color = color,
	}, model)
	sign.CanCollide = false

	-- Stellplaetze
	local slots = Builder.folder("Slots", model)
	for slot = 1, BaseLayout.maxSlots() do
		local plate = Builder.part({
			Name = tostring(slot),
			Size = Vector3.new(Config.Base.SlotSize, 0.5, Config.Base.SlotSize),
			CFrame = BaseBuilder.slotCFrame(index, slot) * CFrame.new(0, -0.25 + 0.05, 0),
			Color = Color3.fromRGB(235, 235, 245),
			CanCollide = false,
		}, slots)
		plate.Transparency = 0.6
		plate:SetAttribute("Slot", slot)
	end

	-- Schutzschild-Kuppel (unsichtbar, bis der Client sie bei aktivem Schild einblendet)
	local dome = Builder.part({
		Name = "ShieldDome",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(size * 1.45, size * 1.45, size * 1.45),
		CFrame = origin,
		Color = Color3.fromRGB(120, 220, 255),
		Material = Enum.Material.ForceField,
		Transparency = 1,
		CanCollide = false,
	}, model)
	dome.CanQuery = false
	dome.CanTouch = false

	-- Spawnpunkt (unsichtbar), vorne in der Basis mit Blick zur Mitte
	local spawnPart = Builder.part({
		Name = "SpawnPoint",
		Size = Vector3.new(4, 0.2, 4),
		CFrame = origin * CFrame.new(0, 0.1, -half + 6),
		Transparency = 1,
		CanCollide = false,
	}, model)
	spawnPart.CanQuery = false
	spawnPart.CanTouch = false

	model.Parent = parent
	return model
end

return BaseBuilder
