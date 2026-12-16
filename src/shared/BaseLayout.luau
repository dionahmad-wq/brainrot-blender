--!strict
-- Reine Mathematik fuer die Lage der Basen und Stellplaetze (ohne Roblox-Typen, damit testbar).
local Config = require(script.Parent.Config)

local BaseLayout = {}

export type Placement = { x: number, z: number, yaw: number }

-- Mittelpunkt der Basis `index` (1..8) und Drehung (Radiant), so dass der Eingang zur Kartenmitte zeigt.
function BaseLayout.base(index: number): Placement
	local map = Config.Map
	local angle = math.rad(map.BaseAngleOffset + (index - 1) * (360 / map.BaseCount))
	local x = math.cos(angle) * map.BaseRadius
	local z = math.sin(angle) * map.BaseRadius
	-- Roblox: Blickrichtung ist -Z. Wir drehen so, dass -Z der Basis zur Mitte zeigt.
	local yaw = math.atan2(x, z)
	return { x = x, z = z, yaw = yaw }
end

-- Position eines Stellplatzes relativ zur Basismitte (lokale Koordinaten).
-- Lokales -Z zeigt zur Kartenmitte (Eingang). Die Plaetze stehen im hinteren Teil der Basis.
function BaseLayout.slotLocal(slot: number): (number, number)
	local base = Config.Base
	local columns = base.SlotColumns
	local row = (slot - 1) // columns
	local column = (slot - 1) % columns
	local x = (column - (columns - 1) / 2) * base.SlotSpacing
	local z = 14 - row * base.SlotSpacing
	return x, z
end

-- Gesamtzahl der Plaetze, die eine Basis maximal haben kann
function BaseLayout.maxSlots(): number
	return Config.Base.SlotsMax + Config.Base.SlotsGamepassBonus
end

return BaseLayout
