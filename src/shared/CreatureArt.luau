--!strict
-- Baut ein Wesen aus Parts: Koerper = Zutat A, Kopf = Zutat B, dazu Kulleraugen, Fuesse, Aermchen
-- und Extras je nach Seltenheit und Mutation. Keine Meshes, keine Unions.
local Config = require(script.Parent.Config)
local Creatures = require(script.Parent.Creatures)
local IngredientArt = require(script.Parent.IngredientArt)

local CreatureArt = {}

export type BuildOptions = {
	-- true: alle Parts verankert (fuer ViewportFrames). false: an den Root geschweisst (fuer die Welt,
	-- dann kann der Client das ganze Wesen mit einem einzigen CFrame wackeln lassen).
	anchored: boolean?,
}

local WHITE = Color3.fromRGB(255, 255, 255)
local BLACK = Color3.fromRGB(20, 20, 25)
local GOLD = Color3.fromRGB(255, 200, 40)

function CreatureArt.rarityColor(rarityId: string): Color3
	local rarity = Creatures.getRarity(rarityId)
	if not rarity then
		return WHITE
	end
	return Color3.fromRGB(rarity.color[1], rarity.color[2], rarity.color[3])
end

local function simplePart(shape: Enum.PartType, size: Vector3, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Shape = shape
	part.Size = size
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

-- Vorderkante (kleinstes Z) und halbe Breite einer Zutat in Studs
local function extents(id: string, scale: number): (number, number)
	local art = IngredientArt.Specs[id]
	local front, halfWidth = 0, 0.5
	for _, spec in art.parts do
		front = math.min(front, (spec.pos.Z - spec.size.Z / 2) * scale)
		halfWidth = math.max(halfWidth, (math.abs(spec.pos.X) + spec.size.X / 2) * scale)
	end
	return front, halfWidth
end

local function mainColor(id: string): Color3
	local art = IngredientArt.Specs[id]
	return if art and art.parts[1] then art.parts[1].color else WHITE
end

function CreatureArt.build(kindKey: string, rarityId: string, mutationId: string?, options: BuildOptions?): Model
	local kind = Creatures.getKind(kindKey)
	assert(kind, "Unbekanntes Wesen: " .. kindKey)
	local mutation = Creatures.getMutation(mutationId)
	local s = if mutation then mutation.scale else 1
	local bodyScale = Config.Creature.BodyScale * s
	local headScale = Config.Creature.HeadScale * s

	local model = Instance.new("Model")
	model.Name = kind.name

	local root = simplePart(Enum.PartType.Block, Vector3.new(1, 1, 1), WHITE)
	root.Name = "Root"
	root.Transparency = 1
	root.CFrame = CFrame.identity
	root.Parent = model
	model.PrimaryPart = root

	local accent = mainColor(kind.head)
	local legHeight = 0.7 * s
	local bodyHeight = IngredientArt.height(kind.body, bodyScale)
	local front, halfWidth = extents(kind.body, bodyScale)

	local function add(part: BasePart, offset: CFrame)
		part.CFrame = offset
		part.Parent = model
	end

	-- Fuesse (Farbe vom Kopf, damit es zusammenpasst)
	for _, side in { -1, 1 } do
		add(
			simplePart(Enum.PartType.Ball, Vector3.new(0.8, 0.8, 0.8) * s, accent),
			CFrame.new(side * 0.55 * s, 0.35 * s, front * 0.3)
		)
	end

	-- Koerper und Kopf aus den Zutaten
	local bodyParts = IngredientArt.addParts(kind.body, model, root, CFrame.new(0, legHeight, 0), bodyScale)
	local headY = legHeight + bodyHeight * 0.9
	local headParts = IngredientArt.addParts(kind.head, model, root, CFrame.new(0, headY, 0), headScale)
	local totalHeight = headY + IngredientArt.height(kind.head, headScale)

	-- Aermchen
	for _, side in { -1, 1 } do
		add(
			simplePart(Enum.PartType.Ball, Vector3.new(0.6, 0.6, 0.6) * s, accent),
			CFrame.new(side * (halfWidth + 0.15 * s), legHeight + bodyHeight * 0.45, 0)
		)
	end

	-- Kulleraugen vorne am Koerper
	local eyeY = legHeight + bodyHeight * 0.62
	local eyeZ = front - 0.1 * s
	local eyeGap = math.clamp(halfWidth * 0.45, 0.35 * s, 0.7 * s)
	for index, side in { -1, 1 } do
		local eyeSize = 0.95 * s
		if rarityId == "Sus" and index == 1 then
			eyeSize = 0.6 * s -- misstrauisch zusammengekniffen
		end
		add(
			simplePart(Enum.PartType.Ball, Vector3.new(eyeSize, eyeSize, eyeSize), WHITE),
			CFrame.new(side * eyeGap, eyeY, eyeZ)
		)
		local lookSide = if rarityId == "Sus" then -0.12 * s else 0
		add(
			simplePart(Enum.PartType.Ball, Vector3.new(eyeSize, eyeSize, eyeSize) * 0.5, BLACK),
			CFrame.new(side * eyeGap + lookSide, eyeY - 0.05 * s, eyeZ - eyeSize * 0.32)
		)
	end

	-- Extras je nach Seltenheit
	if rarityId == "Goofy" then
		add(
			simplePart(Enum.PartType.Block, Vector3.new(0.45, 0.12, 0.6) * s, Color3.fromRGB(255, 110, 150)),
			CFrame.new(0, eyeY - 0.75 * s, eyeZ - 0.15 * s) * CFrame.Angles(math.rad(-25), 0, 0)
		)
	elseif rarityId == "Sigma" then
		add(
			simplePart(Enum.PartType.Block, Vector3.new(eyeGap * 2 + 1.1 * s, 0.45 * s, 0.15 * s), BLACK),
			CFrame.new(0, eyeY + 0.05 * s, eyeZ - 0.5 * s)
		)
	elseif rarityId == "Cooked" then
		for i = 1, 3 do
			local steam = simplePart(Enum.PartType.Ball, Vector3.new(0.5, 0.5, 0.5) * s, Color3.fromRGB(230, 230, 230))
			steam.Transparency = 0.35
			add(steam, CFrame.new((i - 2) * 0.5 * s, totalHeight + 0.2 * s + i * 0.25 * s, 0))
		end
	elseif rarityId == "OHIO" then
		-- Krone und Leuchtring
		for i = 0, 4 do
			local angle = math.rad(i * 72)
			add(
				simplePart(Enum.PartType.Block, Vector3.new(0.3, 0.7, 0.3) * s, GOLD, Enum.Material.Neon),
				CFrame.new(math.cos(angle) * 0.55 * s, totalHeight + 0.3 * s, math.sin(angle) * 0.55 * s)
			)
		end
		local ring = simplePart(Enum.PartType.Cylinder, Vector3.new(0.15, 4.5, 4.5) * s, GOLD, Enum.Material.Neon)
		ring.Transparency = 0.4
		add(ring, CFrame.new(0, 0.08, 0) * CFrame.Angles(0, 0, math.rad(90)))
	end

	-- Mutationen faerben das Wesen
	if mutationId == "Gold" then
		for _, part in bodyParts do
			part.Color = part.Color:Lerp(GOLD, 0.75)
			part.Reflectance = 0.25
		end
		for _, part in headParts do
			part.Color = part.Color:Lerp(GOLD, 0.75)
			part.Reflectance = 0.25
		end
	elseif mutationId == "Rainbow" then
		local all = table.clone(bodyParts)
		for _, part in headParts do
			table.insert(all, part)
		end
		for index, part in all do
			part.Color = Color3.fromHSV((index / #all) % 1, 0.75, 1)
			part:SetAttribute("RainbowIndex", index / #all)
		end
	end

	-- Fuer die Welt: alles an den Root schweissen
	local anchored = options and options.anchored
	if not anchored then
		for _, child in model:GetChildren() do
			if child:IsA("BasePart") and child ~= root then
				child.Anchored = false
				child.Massless = true
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = root
				weld.Part1 = child
				weld.Parent = child
			end
		end
	end

	model:SetAttribute("Height", totalHeight)
	return model
end

return CreatureArt
