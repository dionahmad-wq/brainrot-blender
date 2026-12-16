--!strict
-- Zahlen huebsch anzeigen: 1234 -> "1.2K", 5600000 -> "5.6M"
local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

local function trimZero(text: string): string
	-- "1.0" -> "1"
	local trimmed = string.gsub(text, "%.0$", "")
	return trimmed
end

function Format.short(value: number): string
	if value ~= value then
		return "0"
	end
	local negative = value < 0
	local n = math.abs(value)
	if n < 1000 then
		local text = tostring(math.floor(n))
		return if negative then "-" .. text else text
	end
	local index = 1
	while n >= 1000 and index < #SUFFIXES do
		n /= 1000
		index += 1
	end
	-- Es wird immer abgerundet: Man sieht nie mehr Muenzen, als man hat (999999 -> "999K").
	local text: string
	if n >= 100 then
		text = tostring(math.floor(n))
	else
		text = trimZero(string.format("%.1f", math.floor(n * 10) / 10))
	end
	text ..= SUFFIXES[index]
	return if negative then "-" .. text else text
end

-- 12345 -> "12,345"
function Format.commas(value: number): string
	local text = tostring(math.floor(math.abs(value)))
	local result = string.reverse((string.gsub(string.reverse(text), "(%d%d%d)", "%1,")))
	result = string.gsub(result, "^,", "")
	return if value < 0 then "-" .. result else result
end

-- 75 -> "1:15"
function Format.time(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local hours = s // 3600
	local minutes = (s % 3600) // 60
	local rest = s % 60
	if hours > 0 then
		return string.format("%d:%02d:%02d", hours, minutes, rest)
	end
	return string.format("%d:%02d", minutes, rest)
end

return Format
