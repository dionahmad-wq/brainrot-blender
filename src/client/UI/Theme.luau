--!strict
-- Farben und Schrift fuer die Oberflaeche: knallig, dick, gut lesbar auf dem Handy.
local Theme = {}

Theme.Font = Enum.Font.FredokaOne
Theme.Colors = {
	Coin = Color3.fromRGB(255, 205, 40),
	CoinDark = Color3.fromRGB(150, 95, 0),
	Panel = Color3.fromRGB(255, 255, 255),
	Outline = Color3.fromRGB(35, 25, 60),
	Text = Color3.fromRGB(255, 255, 255),
	TextDark = Color3.fromRGB(35, 25, 60),
	Good = Color3.fromRGB(80, 220, 100),
	Bad = Color3.fromRGB(255, 80, 80),
	Accent = Color3.fromRGB(255, 80, 160),
	Sky = Color3.fromRGB(90, 200, 255),
}

return Theme
