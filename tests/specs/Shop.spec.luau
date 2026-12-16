return function(t)
	local Config = t.load("Config")
	local Shop = t.load("Shop")
	local Creatures = t.load("Creatures")

	t.test("es gibt genau so viele Platz-Preise wie kaufbare Plaetze", function()
		t.eq(#Config.SlotPrices, Shop.maxSlotsToBuy())
		t.eq(Shop.slotPrice(0), Config.SlotPrices[1])
		t.eq(Shop.slotPrice(Shop.maxSlotsToBuy()), nil)
	end)

	t.test("Platz-Preise steigen", function()
		for i = 2, #Config.SlotPrices do
			t.truthy(Config.SlotPrices[i] > Config.SlotPrices[i - 1])
		end
	end)

	t.test("Rebirth wird teurer, Bonus waechst", function()
		t.eq(Shop.rebirthCost(0), Config.Rebirth.BaseCost)
		t.truthy(Shop.rebirthCost(1) > Shop.rebirthCost(0))
		t.eq(Shop.rebirthMultiplier(0), 1)
		t.eq(Shop.rebirthMultiplier(2), 2)
	end)

	t.test("Gamepass-IDs sind Zahlen (0 = noch nicht eingerichtet)", function()
		for name, id in Config.Gamepasses do
			t.truthy(type(id) == "number" and id >= 0 and id % 1 == 0, "Gamepass " .. name)
		end
	end)

	-- Grobe Balancing-Pruefung: Mit vollen Plaetzen der besten normalen Wesen soll der erste
	-- Rebirth weder sofort noch erst nach Stunden erreichbar sein.
	t.test("Balancing: erster Rebirth in 5 bis 60 Minuten (beste Normal-Wesen, alle Plaetze)", function()
		local best = Creatures.income(Creatures.key("fridge", "discoball"), "Normal", nil, 0)
		local perSecond = best * Config.Base.SlotsMax
		local minutes = Shop.rebirthCost(0) / perSecond / 60
		t.truthy(minutes >= 5 and minutes <= 60, "erster Rebirth nach " .. minutes .. " Minuten")
	end)

	t.test("Balancing: erster Stellplatz mit Start-Wesen in wenigen Minuten", function()
		local starter = Creatures.income(Creatures.key("pickle", "sock"), "Normal", nil, 0)
		local minutes = Config.SlotPrices[1] / (starter * Config.Base.SlotsStart) / 60
		t.truthy(minutes <= 15, "erster Platz braucht " .. minutes .. " Minuten")
	end)
end
