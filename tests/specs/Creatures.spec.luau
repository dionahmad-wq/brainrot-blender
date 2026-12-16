return function(t)
	local Config = t.load("Config")
	local Creatures = t.load("Creatures")

	t.test("genau 66 Wesen, alle Schluessel und Namen eindeutig", function()
		t.eq(Creatures.count(), 66, "Anzahl")
		local keys, names = {}, {}
		for _, kind in Creatures.Kinds do
			t.truthy(not keys[kind.key], "doppelter Schluessel " .. kind.key)
			t.truthy(not names[kind.name], "doppelter Name " .. kind.name)
			keys[kind.key] = true
			names[kind.name] = true
		end
	end)

	t.test("Beispiel aus der Spielidee", function()
		local key = Creatures.key("goose", "toaster")
		t.eq(key, "toaster+goose")
		t.eq(Creatures.getKind(key).name, "Toasterino Gansolini")
	end)

	t.test("Reihenfolge der Zutaten egal, gleiche Zutat zweimal ungueltig", function()
		t.eq(Creatures.key("pickle", "sock"), Creatures.key("sock", "pickle"))
		t.eq(Creatures.key("pickle", "pickle"), nil)
		t.eq(Creatures.key("pickle", "gibtsnicht"), nil)
	end)

	t.test("keine doppelten Vokale an der Nahtstelle", function()
		for _, kind in Creatures.Kinds do
			t.truthy(not string.find(kind.name, "[aeiou][aeiou][aeiou]"), "komischer Name " .. kind.name)
		end
		t.truthy(string.find(Creatures.getKind("cactus+discoball").name, " Disk", 1, true), "Disko-Wort")
	end)

	t.test("Seltenheits-Chancen ergeben zusammen 100 %", function()
		for _, kind in Creatures.Kinds do
			local sum = 0
			for _, chance in Creatures.rarityChances(kind.body, kind.head) do
				sum += chance
			end
			t.truthy(math.abs(sum - 1) < 1e-9, "Summe bei " .. kind.key)
		end
	end)

	t.test("OHIO bleibt ultraselten, bessere Zutaten helfen etwas", function()
		local ohio = #Config.Rarities
		local cheap = Creatures.rarityChances("pickle", "sock")[ohio]
		local best = Creatures.rarityChances("fridge", "discoball")[ohio]
		t.truthy(cheap < 0.01, "OHIO mit Billig-Zutaten zu haeufig: " .. cheap)
		t.truthy(best < 0.03, "OHIO mit besten Zutaten zu haeufig: " .. best)
		t.truthy(best > cheap, "bessere Zutaten sollen helfen")
	end)

	t.test("rollRarity: 0 ist Normal, fast 1 ist OHIO", function()
		t.eq(Creatures.rollRarity("pickle", "sock", 0), "Normal")
		t.eq(Creatures.rollRarity("pickle", "sock", 0.99999), "OHIO")
		t.eq(Creatures.rollRarity("pickle", "sock", 1), "OHIO")
	end)

	t.test("Mutation nur mit kleiner Chance", function()
		t.eq(Creatures.rollMutation(0.5, 0.5), nil)
		t.eq(Creatures.rollMutation(Config.Mutations.Chance, 0), nil)
		t.truthy(Creatures.rollMutation(0, 0) ~= nil)
		t.eq(Creatures.rollMutation(0, 0), "Gold")
	end)

	t.test("Einnahmen: Seltenheit und Mutation multiplizieren", function()
		local key = Creatures.key("pickle", "sock")
		local base = Creatures.income(key, "Normal", nil)
		t.truthy(math.abs(base - (2.5 + 3.3) * Config.Creature.IncomeFactor) < 1e-9, "Grundwert")
		t.truthy(math.abs(Creatures.income(key, "OHIO", nil) - base * 25) < 1e-9, "OHIO x25")
		t.truthy(math.abs(Creatures.income(key, "Normal", "Gold") - base * 2) < 1e-9, "Gold x2")
		t.truthy(math.abs(Creatures.income(key, "Normal", nil, 2) - base * 2) < 1e-9, "2 Rebirths = x2")
		t.eq(Creatures.income("gibts+nicht", "Normal", nil), 0)
	end)

	t.test("Balancing: teure Zutaten brauchen laenger bis sie sich lohnen", function()
		local function payback(a, b)
			local price = Config.getIngredient(a).price + Config.getIngredient(b).price
			return price / Creatures.income(Creatures.key(a, b), "Normal", nil)
		end
		local cheap = payback("pickle", "sock")
		local mid = payback("goose", "pizza")
		local top = payback("fridge", "discoball")
		t.truthy(cheap >= 30 and cheap <= 120, "Billig-Wesen lohnt sich nach " .. cheap .. " s")
		t.truthy(mid > cheap, "mittlere Stufe soll laenger brauchen")
		t.truthy(top > mid, "Top-Stufe soll am laengsten brauchen")
	end)

	t.test("Stellplaetze", function()
		t.eq(Creatures.slotCount(0, false), Config.Base.SlotsStart)
		t.eq(Creatures.slotCount(999, false), Config.Base.SlotsMax)
		t.eq(Creatures.slotCount(999, true), Config.Base.SlotsMax + Config.Base.SlotsGamepassBonus)
		local creatures = { a = { slot = 1 }, b = { slot = 3 } }
		t.eq(Creatures.freeSlot(creatures, 6), 2)
		t.eq(Creatures.freeSlot({ a = { slot = 1 } }, 1), nil)
	end)

	t.test("Namensliste (zur Ansicht)", function()
		local list = {}
		for _, kind in Creatures.Kinds do
			table.insert(list, kind.name)
		end
		print("        " .. table.concat(list, ", "))
	end)

	t.test("Stellplaetze reparieren: doppelt, ungueltig, zu viele", function()
		local creatures = {
			a = { slot = 1 },
			b = { slot = 1 },
			c = { slot = 99 },
			d = { slot = 2.5 },
			e = {},
		}
		Creatures.sanitizeSlots(creatures, 4)
		local seen = {}
		local placed = 0
		for _, record in creatures do
			if record.slot then
				t.truthy(not seen[record.slot], "Platz doppelt")
				t.truthy(record.slot >= 1 and record.slot <= 4, "Platz ausserhalb")
				seen[record.slot] = true
				placed += 1
			end
		end
		t.eq(placed, 4, "4 Plaetze belegt, 1 Wesen wartet")
		t.eq(creatures.a.slot, 1, "gueltiger Platz bleibt")
	end)

	t.test("Verkaufspreis ist positiv", function()
		for _, kind in Creatures.Kinds do
			t.truthy(Creatures.sellValue(kind.key, "Normal", nil) >= Config.Creature.SellMinimum)
		end
	end)
end
