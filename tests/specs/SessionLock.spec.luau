return function(t)
	local SessionLock = t.load("SessionLock")

	t.test("leerer Spielstand kann uebernommen werden", function()
		t.eq(SessionLock.decide(nil, "A", 100, 300), "take")
		t.eq(SessionLock.decide({ data = {} }, "A", 100, 300), "take")
	end)

	t.test("fremder frischer Lock blockiert", function()
		t.eq(SessionLock.decide({ lock = { jobId = "B", time = 90 } }, "A", 100, 300), "locked")
	end)

	t.test("eigener Lock ist ok", function()
		t.eq(SessionLock.decide({ lock = { jobId = "A", time = 90 } }, "A", 100, 300), "take")
	end)

	t.test("alter Lock eines abgestuerzten Servers verfaellt", function()
		t.eq(SessionLock.decide({ lock = { jobId = "B", time = 0 } }, "A", 1000, 300), "take")
		t.eq(SessionLock.decide({ lock = { jobId = "B", time = "kaputt" } }, "A", 1000, 300), "take")
	end)

	t.test("speichern nur mit eigenem oder ohne Lock", function()
		t.truthy(SessionLock.canWrite(nil, "A"))
		t.truthy(SessionLock.canWrite({ lock = { jobId = "A", time = 1 } }, "A"))
		t.truthy(not SessionLock.canWrite({ lock = { jobId = "B", time = 1 } }, "A"))
	end)
end
