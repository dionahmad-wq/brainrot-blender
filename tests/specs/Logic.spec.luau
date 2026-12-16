return function(t)
	local Config = t.load("Config")
	local ConveyorMath = t.load("ConveyorMath")
	local BaseLayout = t.load("BaseLayout")
	local RateLimiter = t.load("RateLimiter")
	local DataTemplate = t.load("DataTemplate")

	t.test("Laufband: Fortschritt und Position", function()
		t.eq(ConveyorMath.alpha(10, 10), 0)
		t.eq(ConveyorMath.alpha(10, 10 + Config.Conveyor.TravelTime), 1)
		t.eq(ConveyorMath.xAt(0), Config.Conveyor.StartX)
		t.eq(ConveyorMath.xAt(1), Config.Conveyor.EndX)
	end)

	t.test("Gewichtete Auswahl trifft alle Bereiche", function()
		local weights = { 1, 1, 2 }
		t.eq(ConveyorMath.pickWeighted(weights, 0), 1)
		t.eq(ConveyorMath.pickWeighted(weights, 0.3), 2)
		t.eq(ConveyorMath.pickWeighted(weights, 0.6), 3)
		t.eq(ConveyorMath.pickWeighted(weights, 0.9999), 3)
		t.eq(ConveyorMath.pickWeighted({ 1, 1, 0 }, 1), 2, "Gewicht 0 darf nie gewaehlt werden")
	end)

	t.test("maxTier begrenzt die Stufe", function()
		for i = 0, 50 do
			local id = ConveyorMath.rollIngredient(i / 50, (i * 7 % 50) / 50, 1)
			t.eq(Config.getIngredient(id).tier, 1, "Stufe von " .. id)
		end
	end)

	t.test("rollIngredient gibt immer eine gueltige Zutat", function()
		for a = 0, 20 do
			for b = 0, 20 do
				local id = ConveyorMath.rollIngredient(a / 20 * 0.9999, b / 20 * 0.9999)
				t.truthy(Config.getIngredient(id), "ungueltig: " .. tostring(id))
			end
		end
	end)

	t.test("Basen liegen im Kreis und ueberlappen nicht", function()
		local size = Config.Map.BaseSize
		for i = 1, Config.Map.BaseCount do
			local a = BaseLayout.base(i)
			local distance = math.sqrt(a.x * a.x + a.z * a.z)
			t.truthy(math.abs(distance - Config.Map.BaseRadius) < 0.001, "Radius Basis " .. i)
			t.truthy(
				distance + size / 2 * math.sqrt(2) < Config.Map.IslandRadius,
				"Basis " .. i .. " ragt ueber die Insel"
			)
			for j = i + 1, Config.Map.BaseCount do
				local b = BaseLayout.base(j)
				local dx, dz = a.x - b.x, a.z - b.z
				t.truthy(math.sqrt(dx * dx + dz * dz) > size * math.sqrt(2), "Basen " .. i .. " und " .. j .. " zu nah")
			end
		end
	end)

	t.test("Basis blickt zur Mitte", function()
		for i = 1, Config.Map.BaseCount do
			local p = BaseLayout.base(i)
			-- Blickrichtung (-sin yaw, -cos yaw) muss zur Mitte zeigen
			local lookX, lookZ = -math.sin(p.yaw), -math.cos(p.yaw)
			local length = math.sqrt(p.x * p.x + p.z * p.z)
			local dot = lookX * (-p.x / length) + lookZ * (-p.z / length)
			t.truthy(dot > 0.999, "Basis " .. i .. " schaut nicht zur Mitte")
		end
	end)

	t.test("Stellplaetze liegen innerhalb der Basis und ueberlappen nicht", function()
		local half = Config.Map.BaseSize / 2
		local plate = Config.Base.SlotSize
		local seen = {}
		for slot = 1, BaseLayout.maxSlots() do
			local x, z = BaseLayout.slotLocal(slot)
			t.truthy(math.abs(x) + plate / 2 < half, "Platz " .. slot .. " x")
			t.truthy(math.abs(z) + plate / 2 < half, "Platz " .. slot .. " z")
			for _, other in seen do
				t.truthy(
					math.abs(other[1] - x) >= plate or math.abs(other[2] - z) >= plate,
					"Platz " .. slot .. " ueberlappt"
				)
			end
			table.insert(seen, { x, z })
		end
	end)

	t.test("Laufband liegt auf dem Platz und nicht im Mixer", function()
		local c = Config.Conveyor
		for _, x in { c.StartX, c.EndX } do
			t.truthy(math.sqrt(x * x + c.Z * c.Z) < Config.Map.PlazaRadius, "Bandende ausserhalb des Platzes")
		end
		t.truthy(c.Z - 3 > 9, "Band ueberlappt den Mixer")
	end)

	t.test("RateLimiter mit eigener Uhr", function()
		local time = 0
		local limiter = RateLimiter.new(1, function()
			return time
		end)
		t.truthy(limiter:check("a"))
		t.truthy(not limiter:check("a"), "zu schnell erlaubt")
		t.truthy(limiter:check("b"), "anderer Spieler blockiert")
		time = 0.5
		t.truthy(not limiter:check("a"))
		t.eq(limiter:remaining("a"), 0.5)
		time = 1.01
		t.truthy(limiter:check("a"))
	end)

	t.test("Neuer Spielstand: Startgeld und Startzutaten", function()
		local data = DataTemplate.new()
		t.eq(data.coins, Config.StartCoins)
		t.eq(DataTemplate.ingredientCount(data), #Config.StarterIngredients)
		t.truthy(DataTemplate.ingredientCount(data) <= Config.Inventory.MaxIngredients)
	end)

	t.test("reconcile ergaenzt fehlende Felder und behaelt vorhandene", function()
		local old = { coins = 777, ingredients = { duck = 2 } }
		local data = DataTemplate.reconcile(old)
		t.eq(data.coins, 777)
		t.eq(data.ingredients.duck, 2)
		t.eq(data.rebirths, 0)
		t.truthy(type(data.creatures) == "table")
	end)

	t.test("Vorlagen teilen keine Tabellen", function()
		local a = DataTemplate.new()
		local b = DataTemplate.new()
		a.ingredients.pickle = 99
		t.truthy(b.ingredients.pickle ~= 99)
	end)
end
