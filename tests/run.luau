--!nocheck
-- Testlaeufer fuer Lune. Laedt die "puren" Module aus src/shared so, wie Roblox sie laden
-- wuerde (require(script.Parent.X)), indem `script` und `require` nachgebaut werden.
-- Start: lune run tests/run
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")

local ROOT = "src/shared"

local moduleCache = {}
local makeInstance

-- Dateibaum einmal vorab einlesen: Lune-Dateifunktionen duerfen nicht in Metamethoden laufen.
local files, dirs = {}, {}
local function scan(dir)
	dirs[dir] = true
	for _, entry in fs.readDir(dir) do
		local path = dir .. "/" .. entry
		if fs.isDir(path) then
			scan(path)
		else
			files[path] = true
		end
	end
end
scan(ROOT)

local function resolveChild(dir, name)
	local file = dir .. "/" .. name .. ".luau"
	if files[file] then
		return makeInstance(name, file, nil, dir)
	end
	local folder = dir .. "/" .. name
	if dirs[folder] then
		local init = folder .. "/init.luau"
		return makeInstance(name, if files[init] then init else nil, folder, dir)
	end
	return nil
end

-- Ein falsches "Instance"-Objekt: kennt seinen Dateipfad und findet Kinder ueber das Dateisystem
function makeInstance(name, file, childDir, parentDir)
	local instance = { Name = name, __file = file }
	return setmetatable(instance, {
		__index = function(_, key)
			if key == "Parent" then
				if parentDir == nil then
					return nil
				end
				local grandParent = string.match(parentDir, "^(.*)/[^/]+$")
				local parentName = string.match(parentDir, "([^/]+)$")
				return makeInstance(parentName, nil, parentDir, grandParent)
			end
			if childDir then
				local child = resolveChild(childDir, key)
				if child then
					return child
				end
			end
			error("Kein Kind '" .. tostring(key) .. "' in " .. tostring(childDir or file), 2)
		end,
	})
end

local function loadModule(instance)
	local file = rawget(instance, "__file")
	assert(file, "Modul ohne Datei")
	if moduleCache[file] ~= nil then
		return moduleCache[file]
	end
	local source = fs.readFile(file)
	local env = setmetatable({
		script = instance,
		require = function(target)
			if type(target) == "table" and rawget(target, "__file") then
				return loadModule(target)
			end
			return require(target)
		end,
	}, { __index = _G })
	local chunk = luau.load(source, { debugName = file, environment = env })
	local result = chunk()
	moduleCache[file] = result
	return result
end

local shared = makeInstance("Shared", nil, ROOT, "src")

-- Mini-Testframework
local passed, failed = 0, 0
local function test(name, fn)
	local ok, err = pcall(fn)
	if ok then
		passed += 1
		print("  ok    " .. name)
	else
		failed += 1
		print("  FAIL  " .. name .. "\n        " .. tostring(err))
	end
end

local function expectEqual(actual, expected, message)
	if actual ~= expected then
		error(string.format("%s: erwartet %s, bekommen %s", message or "Wert", tostring(expected), tostring(actual)), 2)
	end
end

local function expectTrue(value, message)
	if not value then
		error(message or "erwartet true", 2)
	end
end

local context = {
	test = test,
	eq = expectEqual,
	truthy = expectTrue,
	load = function(name)
		return loadModule(shared[name])
	end,
}

local specs = fs.readDir("tests/specs")
table.sort(specs)
for _, fileName in specs do
	if string.match(fileName, "%.spec%.luau$") then
		print(fileName)
		local source = fs.readFile("tests/specs/" .. fileName)
		local chunk = luau.load(source, { debugName = fileName })
		local spec = chunk()
		spec(context)
	end
end

print(string.format("\n%d bestanden, %d fehlgeschlagen", passed, failed))
process.exit(if failed > 0 then 1 else 0)
