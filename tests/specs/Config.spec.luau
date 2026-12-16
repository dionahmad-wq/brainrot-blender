return function(t)
	local Config = t.load("Config")
	local Lang = t.load("Lang")

	t.test("genau 12 Zutaten mit eindeutigen IDs", function()
		t.eq(#Config.Ingredients, 12, "Anzahl")
		local seen = {}
		for _, ingredient in Config.Ingredients do
			t.truthy(not seen[ingredient.id], "doppelte ID " .. ingredient.id)
			seen[ingredient.id] = true
		end
	end)

	t.test("Preise und Werte steigen mit der Stufe", function()
		local previousTier, previousPrice = 0, 0
		for _, ingredient in Config.Ingredients do
			t.truthy(ingredient.tier >= previousTier, "Stufe sortiert bei " .. ingredient.id)
			t.truthy(ingredient.price >= previousPrice, "Preis sortiert bei " .. ingredient.id)
			t.truthy(ingredient.value > 0, "Wert > 0 bei " .. ingredient.id)
			previousTier, previousPrice = ingredient.tier, ingredient.price
		end
	end)

	t.test("jede Stufe im Laufband hat Zutaten", function()
		for tier = 1, #Config.Conveyor.TierWeights do
			local found = false
			for _, ingredient in Config.Ingredients do
				if ingredient.tier == tier then
					found = true
				end
			end
			t.truthy(found, "Stufe " .. tier .. " hat keine Zutat")
		end
	end)

	t.test("Startgeld reicht fuer die billigste Zutat", function()
		t.truthy(Config.StartCoins >= Config.Ingredients[1].price)
	end)

	t.test("jede Zutat hat einen Namen in jeder Sprache", function()
		for _, language in Lang.Supported do
			for _, ingredient in Config.Ingredients do
				t.truthy(Lang.Strings[language]["ing." .. ingredient.id], language .. " fehlt ing." .. ingredient.id)
			end
		end
	end)

	t.test("Config ist eingefroren", function()
		t.truthy(table.isfrozen(Config))
	end)
end
