return function(t)
	local Config = t.load("Config")
	local Rewards = t.load("Rewards")
	local HOUR = 3600

	t.test("Taegliche Belohnung: erstes Mal Tag 1", function()
		local r = Rewards.daily(0, 0, 1000000)
		t.truthy(r.ok)
		t.eq(r.streak, 1)
		t.eq(r.coins, Config.Daily.Rewards[1])
	end)

	t.test("Taegliche Belohnung: zu frueh", function()
		local r = Rewards.daily(1000000, 1, 1000000 + 5 * HOUR)
		t.truthy(not r.ok)
		t.eq(r.wait, Config.Daily.Cooldown - 5 * HOUR)
	end)

	t.test("Taegliche Belohnung: Serie steigt und faengt nach Tag 7 neu an", function()
		local r = Rewards.daily(1000000, 1, 1000000 + 24 * HOUR)
		t.eq(r.streak, 2)
		t.eq(r.coins, Config.Daily.Rewards[2])
		local wrap = Rewards.daily(1000000, 7, 1000000 + 24 * HOUR)
		t.eq(wrap.coins, Config.Daily.Rewards[1])
	end)

	t.test("Taegliche Belohnung: zu lange weg = Serie zurueck", function()
		local r = Rewards.daily(1000000, 5, 1000000 + 72 * HOUR)
		t.eq(r.streak, 1)
	end)

	t.test("Offline: hoechstens 8 Stunden, halber Wert", function()
		t.eq(Rewards.offline(0, 100, 10), 0)
		t.eq(Rewards.offline(100, 130, 10), 0)
		t.eq(Rewards.offline(0 + 1, 1 + 1000, 2), math.floor(1000 * 2 * Config.Offline.Factor))
		t.eq(Rewards.offline(1, 1 + 100 * HOUR, 1), math.floor(Config.Offline.MaxSeconds * Config.Offline.Factor))
	end)

	t.test("Sammelbuch-Meilensteine", function()
		t.truthy(Rewards.canClaimBook(1, 10, {}))
		t.truthy(not Rewards.canClaimBook(1, 9, {}))
		t.truthy(not Rewards.canClaimBook(1, 10, { ["10"] = true }))
		t.truthy(not Rewards.canClaimBook(99, 66, {}))
		t.eq(Config.Book.Milestones[#Config.Book.Milestones].count, 66, "letzter Meilenstein = alle 66")
		t.eq(Rewards.countDiscovered({ a = true, b = true, c = false }), 2)
	end)

	t.test("Events wiederholen sich nicht direkt", function()
		for i = 0, 20 do
			local roll = i / 20 * 0.9999
			for _, previous in Config.Events.List do
				t.truthy(Rewards.nextEvent(previous, roll) ~= previous, "Wiederholung bei " .. previous)
			end
		end
	end)
end
