return function(t)
	local Lang = t.load("Lang")

	t.test("alle Sprachen haben dieselben Schluessel", function()
		for _, a in Lang.Supported do
			for _, b in Lang.Supported do
				for key in Lang.Strings[a] do
					t.truthy(Lang.Strings[b][key], b .. " fehlt '" .. key .. "'")
				end
			end
		end
	end)

	t.test("Platzhalter werden ersetzt", function()
		t.eq(Lang.get("de", "base.owner", { name = "Kim" }), "Basis von Kim")
		t.eq(Lang.get("en", "base.owner", { name = "Kim" }), "Kim's Base")
	end)

	t.test("unbekannte Sprache faellt auf Englisch zurueck", function()
		t.eq(Lang.get("xx", "error.coins"), "Not enough coins!")
	end)

	t.test("unbekannter Schluessel gibt den Schluessel zurueck", function()
		t.eq(Lang.get("de", "gibt.es.nicht"), "gibt.es.nicht")
	end)

	t.test("Sprache aus Roblox-Locale", function()
		t.eq(Lang.fromLocale("de-de"), "de")
		t.eq(Lang.fromLocale("de-at"), "de")
		t.eq(Lang.fromLocale("en-us"), "en")
		t.eq(Lang.fromLocale("fr-fr"), "en")
		t.eq(Lang.fromLocale(nil), "en")
	end)

	t.test("Tutorial-Texte haben hoechstens 5 Woerter", function()
		for _, language in Lang.Supported do
			for key, text in Lang.Strings[language] do
				if string.sub(key, 1, 4) == "tut." then
					local words = 0
					for _ in string.gmatch(text, "%S+") do
						words += 1
					end
					t.truthy(words <= 5, language .. " " .. key .. " hat " .. words .. " Woerter")
				end
			end
		end
	end)

	t.test("Platzhalter in beiden Sprachen gleich", function()
		for key, english in Lang.Strings.en do
			local german = Lang.Strings.de[key]
			for name in string.gmatch(english, "{(%w+)}") do
				t.truthy(
					string.find(german, "{" .. name .. "}", 1, true),
					key .. ": {" .. name .. "} fehlt auf Deutsch"
				)
			end
		end
	end)
end
