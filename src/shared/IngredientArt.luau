--!strict
-- Aussehen der 12 Zutaten, gebaut nur aus einfachen Parts (keine Meshes, keine Unions).
-- Jede Zutat steht auf dem Boden: y = 0 ist die Unterkante, Blickrichtung ist -Z.
-- Die gleichen Bauplaene werden spaeter fuer die Wesen benutzt (Koerper und Kopf).

export type Shape = "Block" | "Ball" | "Cylinder" | "Wedge"

export type PartSpec = {
	shape: Shape,
	size: Vector3,
	pos: Vector3,
	rot: Vector3?, -- Grad
	color: Color3,
	material: Enum.Material?,
	reflectance: number?,
}

export type ArtSpec = {
	height: number,
	parts: { PartSpec },
}

local V = Vector3.new
local RGB = Color3.fromRGB
local UP = V(0, 0, 90) -- Zylinder senkrecht stellen (Zylinder liegen in Roblox entlang X)

local IngredientArt = {}

local GREEN = RGB(96, 178, 64)
local DARK_GREEN = RGB(58, 128, 42)
local YELLOW = RGB(255, 214, 58)
local ORANGE = RGB(255, 140, 30)
local WHITE = RGB(245, 245, 240)
local BLACK = RGB(30, 30, 35)
local GOLD = RGB(245, 190, 50)

IngredientArt.Specs = {
	pickle = {
		height = 3.4,
		parts = {
			{ shape = "Cylinder", size = V(2.0, 1.4, 1.4), pos = V(0, 1.7, 0), rot = UP, color = GREEN },
			{ shape = "Ball", size = V(1.4, 1.4, 1.4), pos = V(0, 0.7, 0), color = GREEN },
			{ shape = "Ball", size = V(1.4, 1.4, 1.4), pos = V(0, 2.7, 0), color = GREEN },
			{ shape = "Ball", size = V(0.4, 0.4, 0.4), pos = V(0.62, 2.0, -0.25), color = DARK_GREEN },
			{ shape = "Ball", size = V(0.4, 0.4, 0.4), pos = V(-0.6, 1.3, -0.3), color = DARK_GREEN },
			{ shape = "Ball", size = V(0.4, 0.4, 0.4), pos = V(0.2, 0.9, -0.62), color = DARK_GREEN },
		},
	},
	sock = {
		height = 3.2,
		parts = {
			{ shape = "Block", size = V(1.1, 2.8, 0.8), pos = V(0, 1.8, 0), color = WHITE },
			{ shape = "Block", size = V(1.9, 0.9, 0.8), pos = V(0.4, 0.45, 0), color = WHITE },
			{ shape = "Block", size = V(1.15, 0.35, 0.85), pos = V(0, 2.8, 0), color = RGB(230, 60, 60) },
			{ shape = "Block", size = V(1.15, 0.35, 0.85), pos = V(0, 2.3, 0), color = RGB(60, 120, 230) },
			{ shape = "Ball", size = V(0.5, 0.5, 0.5), pos = V(1.2, 0.5, 0), color = RGB(170, 200, 90) },
		},
	},
	banana = {
		height = 2.0,
		parts = {
			{ shape = "Cylinder", size = V(1.6, 0.8, 0.8), pos = V(0, 0.6, 0), color = YELLOW },
			{ shape = "Cylinder", size = V(1.4, 0.8, 0.8), pos = V(-1.2, 1.05, 0), rot = V(0, 0, -40), color = YELLOW },
			{ shape = "Cylinder", size = V(1.4, 0.8, 0.8), pos = V(1.2, 1.05, 0), rot = V(0, 0, 40), color = YELLOW },
			{ shape = "Ball", size = V(0.8, 0.8, 0.8), pos = V(-0.75, 0.65, 0), color = YELLOW },
			{ shape = "Ball", size = V(0.8, 0.8, 0.8), pos = V(0.75, 0.65, 0), color = YELLOW },
			{ shape = "Ball", size = V(0.4, 0.4, 0.4), pos = V(-1.72, 1.5, 0), color = RGB(110, 80, 40) },
			{ shape = "Ball", size = V(0.4, 0.4, 0.4), pos = V(1.72, 1.5, 0), color = RGB(110, 80, 40) },
		},
	},
	duck = {
		height = 3.35,
		parts = {
			{ shape = "Ball", size = V(2.4, 2.4, 2.4), pos = V(0, 1.2, 0), color = RGB(255, 210, 40) },
			{ shape = "Ball", size = V(1.5, 1.5, 1.5), pos = V(0, 2.6, -0.5), color = RGB(255, 210, 40) },
			{ shape = "Block", size = V(0.9, 0.35, 0.7), pos = V(0, 2.5, -1.35), color = ORANGE },
			{ shape = "Ball", size = V(0.8, 0.8, 0.8), pos = V(0, 1.8, 1.1), color = RGB(255, 210, 40) },
			{ shape = "Ball", size = V(0.25, 0.25, 0.25), pos = V(0.35, 2.85, -1.15), color = BLACK },
			{ shape = "Ball", size = V(0.25, 0.25, 0.25), pos = V(-0.35, 2.85, -1.15), color = BLACK },
		},
	},
	toaster = {
		height = 2.65,
		parts = {
			{
				shape = "Block",
				size = V(2.6, 1.8, 1.6),
				pos = V(0, 0.95, 0),
				color = RGB(190, 196, 208),
				material = Enum.Material.Metal,
			},
			{ shape = "Block", size = V(0.35, 0.06, 1.2), pos = V(0.5, 1.86, 0), color = BLACK },
			{ shape = "Block", size = V(0.35, 0.06, 1.2), pos = V(-0.5, 1.86, 0), color = BLACK },
			{ shape = "Block", size = V(0.25, 0.9, 1.1), pos = V(0.5, 2.2, 0), color = RGB(222, 170, 100) },
			{ shape = "Block", size = V(0.25, 0.9, 1.1), pos = V(-0.5, 2.2, 0), color = RGB(222, 170, 100) },
			{ shape = "Block", size = V(0.25, 0.25, 0.5), pos = V(1.4, 1.2, 0), color = RGB(230, 60, 60) },
		},
	},
	brush = {
		height = 3.75,
		parts = {
			{ shape = "Cylinder", size = V(2.6, 0.35, 0.35), pos = V(0, 2.2, 0), rot = UP, color = WHITE },
			{ shape = "Cylinder", size = V(0.9, 1.5, 1.5), pos = V(0, 0.45, 0), rot = UP, color = RGB(120, 200, 255) },
			{ shape = "Ball", size = V(0.5, 0.5, 0.5), pos = V(0, 3.5, 0), color = RGB(120, 200, 255) },
		},
	},
	goose = {
		height = 3.75,
		parts = {
			{ shape = "Ball", size = V(2.2, 2.2, 2.2), pos = V(0, 1.1, 0.2), color = WHITE },
			{ shape = "Cylinder", size = V(1.6, 0.45, 0.45), pos = V(0, 2.5, -0.7), rot = UP, color = WHITE },
			{ shape = "Ball", size = V(0.9, 0.9, 0.9), pos = V(0, 3.3, -0.75), color = WHITE },
			{ shape = "Block", size = V(0.35, 0.3, 0.7), pos = V(0, 3.22, -1.4), color = ORANGE },
			{ shape = "Ball", size = V(0.2, 0.2, 0.2), pos = V(0.3, 3.45, -1.05), color = BLACK },
			{ shape = "Ball", size = V(0.2, 0.2, 0.2), pos = V(-0.3, 3.45, -1.05), color = BLACK },
		},
	},
	pizza = {
		height = 2.8,
		parts = {
			{ shape = "Wedge", size = V(0.35, 2.8, 2.0), pos = V(0, 1.4, 0), color = RGB(252, 204, 86) },
			{ shape = "Block", size = V(0.5, 0.5, 2.05), pos = V(0, 0.25, 0), color = RGB(200, 130, 60) },
			{ shape = "Cylinder", size = V(0.1, 0.55, 0.55), pos = V(0.2, 0.9, 0.45), color = RGB(210, 50, 40) },
			{ shape = "Cylinder", size = V(0.1, 0.5, 0.5), pos = V(0.2, 1.7, 0.6), color = RGB(210, 50, 40) },
			{ shape = "Cylinder", size = V(0.1, 0.55, 0.55), pos = V(-0.2, 0.9, 0.45), color = RGB(210, 50, 40) },
			{ shape = "Cylinder", size = V(0.1, 0.5, 0.5), pos = V(-0.2, 1.7, 0.6), color = RGB(210, 50, 40) },
		},
	},
	cactus = {
		height = 4.1,
		parts = {
			{ shape = "Cylinder", size = V(0.8, 1.6, 1.6), pos = V(0, 0.4, 0), rot = UP, color = RGB(205, 110, 70) },
			{ shape = "Cylinder", size = V(2.4, 1.2, 1.2), pos = V(0, 2.0, 0), rot = UP, color = RGB(70, 160, 80) },
			{ shape = "Ball", size = V(1.2, 1.2, 1.2), pos = V(0, 3.2, 0), color = RGB(70, 160, 80) },
			{ shape = "Cylinder", size = V(0.8, 0.55, 0.55), pos = V(0.8, 1.9, 0), color = RGB(70, 160, 80) },
			{
				shape = "Cylinder",
				size = V(1.0, 0.55, 0.55),
				pos = V(1.2, 2.35, 0),
				rot = UP,
				color = RGB(70, 160, 80),
			},
			{ shape = "Cylinder", size = V(0.8, 0.55, 0.55), pos = V(-0.8, 1.6, 0), color = RGB(70, 160, 80) },
			{
				shape = "Cylinder",
				size = V(0.9, 0.55, 0.55),
				pos = V(-1.2, 2.0, 0),
				rot = UP,
				color = RGB(70, 160, 80),
			},
			{ shape = "Ball", size = V(0.6, 0.6, 0.6), pos = V(0, 3.8, 0), color = RGB(255, 110, 190) },
		},
	},
	trumpet = {
		height = 2.2,
		parts = {
			{ shape = "Cylinder", size = V(2.6, 0.35, 0.35), pos = V(0, 1.4, 0), color = GOLD, reflectance = 0.15 },
			{ shape = "Cylinder", size = V(0.4, 1.5, 1.5), pos = V(1.45, 1.4, 0), color = GOLD, reflectance = 0.15 },
			{ shape = "Cylinder", size = V(0.4, 0.9, 0.9), pos = V(1.1, 1.4, 0), color = GOLD, reflectance = 0.15 },
			{ shape = "Cylinder", size = V(0.3, 0.5, 0.5), pos = V(-1.4, 1.4, 0), color = GOLD, reflectance = 0.15 },
			{ shape = "Cylinder", size = V(0.6, 0.3, 0.3), pos = V(-0.35, 1.85, 0), rot = UP, color = GOLD },
			{ shape = "Cylinder", size = V(0.6, 0.3, 0.3), pos = V(0, 1.85, 0), rot = UP, color = GOLD },
			{ shape = "Cylinder", size = V(0.6, 0.3, 0.3), pos = V(0.35, 1.85, 0), rot = UP, color = GOLD },
			{ shape = "Block", size = V(1.6, 0.3, 0.3), pos = V(0, 0.9, 0), color = GOLD, reflectance = 0.15 },
		},
	},
	fridge = {
		height = 3.4,
		parts = {
			{ shape = "Block", size = V(2.0, 3.4, 1.8), pos = V(0, 1.7, 0), color = RGB(240, 244, 250) },
			{ shape = "Block", size = V(2.02, 0.08, 1.82), pos = V(0, 2.3, 0), color = RGB(150, 160, 175) },
			{ shape = "Block", size = V(0.15, 0.7, 0.15), pos = V(0.7, 2.8, -0.95), color = RGB(150, 160, 175) },
			{ shape = "Block", size = V(0.15, 0.7, 0.15), pos = V(0.7, 1.6, -0.95), color = RGB(150, 160, 175) },
			{ shape = "Block", size = V(0.35, 0.35, 0.06), pos = V(-0.4, 2.9, -0.92), color = RGB(255, 90, 90) },
			{ shape = "Block", size = V(0.35, 0.35, 0.06), pos = V(-0.1, 1.5, -0.92), color = RGB(90, 200, 255) },
		},
	},
	discoball = {
		height = 3.3,
		parts = {
			{
				shape = "Ball",
				size = V(2.4, 2.4, 2.4),
				pos = V(0, 1.5, 0),
				color = RGB(215, 218, 235),
				material = Enum.Material.Foil,
				reflectance = 0.35,
			},
			{ shape = "Cylinder", size = V(0.6, 0.2, 0.2), pos = V(0, 3.0, 0), rot = UP, color = RGB(120, 120, 130) },
			{
				shape = "Block",
				size = V(0.35, 0.35, 0.35),
				pos = V(1.0, 1.9, -0.5),
				color = RGB(255, 80, 200),
				material = Enum.Material.Neon,
			},
			{
				shape = "Block",
				size = V(0.35, 0.35, 0.35),
				pos = V(-0.8, 1.1, -0.8),
				color = RGB(80, 220, 255),
				material = Enum.Material.Neon,
			},
			{
				shape = "Block",
				size = V(0.35, 0.35, 0.35),
				pos = V(0.2, 2.5, -0.85),
				color = RGB(255, 240, 80),
				material = Enum.Material.Neon,
			},
		},
	},
} :: { [string]: ArtSpec }

local function makePart(spec: PartSpec, scale: number): BasePart
	local part: BasePart
	if spec.shape == "Wedge" then
		part = Instance.new("WedgePart")
	else
		local p = Instance.new("Part")
		if spec.shape == "Ball" then
			p.Shape = Enum.PartType.Ball
		elseif spec.shape == "Cylinder" then
			p.Shape = Enum.PartType.Cylinder
		else
			p.Shape = Enum.PartType.Block
		end
		part = p
	end
	part.Size = spec.size * scale
	part.Color = spec.color
	part.Material = spec.material or Enum.Material.SmoothPlastic
	part.Reflectance = spec.reflectance or 0
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

local function rotation(spec: PartSpec): CFrame
	local rot = spec.rot
	if not rot then
		return CFrame.identity
	end
	return CFrame.Angles(math.rad(rot.X), math.rad(rot.Y), math.rad(rot.Z))
end

-- Baut Teile einer Zutat in ein vorhandenes Model ein. `offset` ist relativ zum Wurzel-Part.
-- Gibt die Liste der neuen Parts zurueck.
function IngredientArt.addParts(
	id: string,
	model: Model,
	root: BasePart,
	offset: CFrame,
	scale: number,
	tint: Color3?
): { BasePart }
	local art = IngredientArt.Specs[id]
	assert(art, "Unbekannte Zutat: " .. id)
	local created = {}
	for _, spec in art.parts do
		local part = makePart(spec, scale)
		if tint then
			part.Color = part.Color:Lerp(tint, 0.65)
		end
		part.CFrame = root.CFrame * offset * CFrame.new(spec.pos * scale) * rotation(spec)
		part.Parent = model
		table.insert(created, part)
	end
	return created
end

-- Baut ein eigenstaendiges Model einer Zutat. PrimaryPart "Root" liegt unten in der Mitte.
function IngredientArt.build(id: string, scale: number?): Model
	local s = scale or 1
	local model = Instance.new("Model")
	model.Name = id
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(0.2, 0.2, 0.2)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.CFrame = CFrame.identity
	root.Parent = model
	model.PrimaryPart = root
	IngredientArt.addParts(id, model, root, CFrame.identity, s)
	return model
end

function IngredientArt.height(id: string, scale: number?): number
	local art = IngredientArt.Specs[id]
	return (if art then art.height else 2) * (scale or 1)
end

return IngredientArt
