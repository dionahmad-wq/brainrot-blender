-- Prueft Projektregeln im ganzen Quellcode (nicht nur shared).
return function(t)
	local fs = require("@lune/fs")

	local files = {}
	local function walk(dir)
		for _, entry in fs.readDir(dir) do
			local path = dir .. "/" .. entry
			if fs.isDir(path) then
				walk(path)
			elseif string.match(path, "%.luau$") then
				table.insert(files, { path = path, source = fs.readFile(path) })
			end
		end
	end
	walk("src")

	t.test("keine verbotenen Instanz-Typen (Publishing-API)", function()
		local forbidden = {
			"UnionOperation",
			"PartOperation",
			"EditableMesh",
			"EditableImage",
			"SurfaceAppearance",
			"BaseWrap",
			"WrapLayer",
			"WrapTarget",
			"NegateOperation",
		}
		for _, file in files do
			for _, name in forbidden do
				t.truthy(not string.find(file.source, name, 1, true), file.path .. " benutzt " .. name)
			end
		end
	end)

	t.test("jede Datei beginnt mit --!strict", function()
		for _, file in files do
			t.truthy(string.sub(file.source, 1, 9) == "--!strict", file.path .. " ohne --!strict")
		end
	end)

	t.test("keine erfundenen Asset-IDs im Code", function()
		for _, file in files do
			t.truthy(not string.find(file.source, "rbxassetid://%d"), file.path .. " enthaelt eine Asset-ID")
		end
	end)

	t.test("Remotes nur ueber Net (kein Instance.new RemoteEvent ausserhalb)", function()
		for _, file in files do
			if not string.find(file.path, "Net.luau", 1, true) then
				t.truthy(not string.find(file.source, 'Instance.new("RemoteEvent")', 1, true), file.path)
				t.truthy(not string.find(file.source, 'Instance.new("RemoteFunction")', 1, true), file.path)
			end
		end
	end)

	t.test("kein Kauf von Muenzen gegen Robux (keine Developer Products)", function()
		for _, file in files do
			t.truthy(
				not string.find(file.source, "ProcessReceipt", 1, true),
				file.path .. " verkauft Developer Products"
			)
			t.truthy(not string.find(file.source, "PromptProductPurchase", 1, true), file.path)
		end
	end)
end
