--!strict
-- Menue-Knoepfe rechts (Sammelbuch, Taeglich, Optionen; Shop kommt dazu) und ihre Fenster.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local CreatureArt = require(Shared.CreatureArt)
local Creatures = require(Shared.Creatures)
local Format = require(Shared.Format)
local Lang = require(Shared.Lang)
local Net = require(Shared.Net)
local Rewards = require(Shared.Rewards)

local ClientState = require(script.Parent.Parent.ClientState)
local Panels = require(script.Parent.Panels)
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)

local Menu = {}

local buttons: { [string]: TextButton } = {}
local dailyDot: Frame
local bookPage = 1
local extraPanels: { [string]: () -> () } = {}

-- Fuer den Shop (Etappe e): weitere Menuepunkte koennen sich hier eintragen
function Menu.register(name: string, open: () -> ())
	extraPanels[name] = open
end

local function darken(model: Model)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Color = Color3.fromRGB(25, 20, 45)
			part.Material = Enum.Material.SmoothPlastic
			part.Reflectance = 0
		end
	end
end

local function creatureCard(kind: Creatures.Kind, known: boolean, parent: Instance)
	local card = Ui.new("Frame", {
		BackgroundColor3 = if known then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(120, 110, 160),
		ZIndex = 43,
		Parent = parent,
	}, { Ui.corner(12), Ui.stroke(3) })
	local holder = Ui.new("Frame", {
		Size = UDim2.new(1, 0, 1, -22),
		BackgroundTransparency = 1,
		ZIndex = 43,
		Parent = card,
	})
	local model = CreatureArt.build(kind.key, "Normal", nil, { anchored = true })
	if not known then
		darken(model)
	end
	local height = (model:GetAttribute("Height") :: number?) or 6
	local viewport = Ui.viewport(model, height, holder)
	viewport.ZIndex = 43
	Ui.label({
		Text = if known then kind.name else ClientState.text("book.unknown"),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 3, 1, -2),
		Size = UDim2.new(1, -6, 0, 20),
		TextColor3 = if known then Theme.Colors.TextDark else Theme.Colors.Text,
		ZIndex = 44,
		Parent = card,
	})
	Ui.label({
		Text = "#" .. kind.index,
		Position = UDim2.fromOffset(4, 2),
		Size = UDim2.fromOffset(34, 16),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 44,
		Parent = card,
	})
end

local function openBook()
	local discovered = (ClientState.data.discovered or {}) :: { [string]: boolean }
	local claimed = (ClientState.data.bookRewards or {}) :: { [string]: boolean }
	local count = Rewards.countDiscovered(discovered)
	local total = Creatures.count()
	local pages = math.ceil(total / Config.Book.PageSize)
	bookPage = math.clamp(bookPage, 1, pages)

	Panels.open("book", ClientState.text("book.title"), function(content)
		Ui.label({
			Text = ClientState.text("book.progress", { count = count, total = total }),
			Size = UDim2.new(1, 0, 0, 26),
			TextColor3 = Theme.Colors.Coin,
			ZIndex = 43,
			Parent = content,
		})
		-- Meilensteine
		local milestones = Ui.new("Frame", {
			Position = UDim2.fromOffset(0, 30),
			Size = UDim2.new(1, 0, 0, 44),
			BackgroundTransparency = 1,
			ZIndex = 43,
			Parent = content,
		}, {
			Ui.new("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				Padding = UDim.new(0, 6),
			}),
		})
		for index, milestone in Config.Book.Milestones do
			local done = claimed[tostring(milestone.count)] == true
			local ready = Rewards.canClaimBook(index, count, claimed)
			local text = if done
				then "✓ " .. milestone.count
				elseif ready then ClientState.text("book.claim") .. " $" .. Format.short(milestone.coins)
				else milestone.count .. ": $" .. Format.short(milestone.coins)
			local button = Panels.button(
				text,
				if ready then Theme.Colors.Good elseif done then Color3.fromRGB(120, 120, 150) else Theme.Colors.Sky,
				milestones,
				{ Size = UDim2.new(0.24, -6, 1, 0) }
			)
			button.Activated:Connect(function()
				if ready then
					Net.get("ClaimBook"):FireServer(index)
				end
			end)
		end
		-- Karten
		local grid = Ui.new("Frame", {
			Position = UDim2.fromOffset(0, 80),
			Size = UDim2.new(1, 0, 1, -130),
			BackgroundTransparency = 1,
			ZIndex = 43,
			Parent = content,
		}, {
			Ui.new("UIGridLayout", {
				CellSize = UDim2.new(0.25, -6, 0.333, -6),
				CellPadding = UDim2.fromOffset(6, 6),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		local first = (bookPage - 1) * Config.Book.PageSize + 1
		for i = first, math.min(first + Config.Book.PageSize - 1, total) do
			local kind = Creatures.Kinds[i]
			creatureCard(kind, discovered[kind.key] == true, grid)
		end
		-- Blaettern
		local prev = Panels.button("◀", Theme.Colors.Accent, content, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.fromOffset(70, 44),
		})
		local nextButton = Panels.button("▶", Theme.Colors.Accent, content, {
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.fromScale(1, 1),
			Size = UDim2.fromOffset(70, 44),
		})
		Ui.label({
			Text = bookPage .. " / " .. pages,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.fromOffset(120, 40),
			ZIndex = 43,
			Parent = content,
		})
		prev.Activated:Connect(function()
			bookPage = if bookPage <= 1 then pages else bookPage - 1
			Panels.close()
			openBook()
		end)
		nextButton.Activated:Connect(function()
			bookPage = if bookPage >= pages then 1 else bookPage + 1
			Panels.close()
			openBook()
		end)
	end)
end

local function openDaily()
	local data = ClientState.data
	local lastDaily = data.lastDaily or 0
	local streak = data.dailyStreak or 0
	local rebirths = data.rebirths or 0
	local status = Rewards.daily(lastDaily, streak, os.time())
	local nextDay = Rewards.nextDay(lastDaily, streak, os.time())
	Panels.open("daily", ClientState.text("daily.title"), function(content)
		local row = Ui.new("Frame", {
			Size = UDim2.fromScale(1, 0.6),
			BackgroundTransparency = 1,
			ZIndex = 43,
			Parent = content,
		}, {
			Ui.new("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 5),
			}),
		})
		for day, amount in Config.Daily.Rewards do
			local isNext = day == nextDay
			local box = Ui.new("Frame", {
				Size = UDim2.new(1 / 7, -5, if isNext then 0.95 else 0.75, 0),
				BackgroundColor3 = if isNext then Theme.Colors.Coin else Color3.fromRGB(90, 70, 160),
				ZIndex = 43,
				Parent = row,
			}, { Ui.corner(12), Ui.stroke(3) })
			Ui.label({
				Text = ClientState.text("daily.day", { day = day }),
				Size = UDim2.fromScale(1, 0.4),
				ZIndex = 44,
				Parent = box,
			})
			Ui.label({
				Text = "$" .. Format.short(amount * (1 + rebirths)),
				Position = UDim2.fromScale(0, 0.45),
				Size = UDim2.fromScale(1, 0.45),
				ZIndex = 44,
				Parent = box,
			})
		end
		local claim = Panels.button(
			if status.ok
				then ClientState.text("daily.claim")
				else ClientState.text("daily.wait", { time = Format.time(status.wait) }),
			if status.ok then Theme.Colors.Good else Color3.fromRGB(130, 130, 150),
			content,
			{
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromScale(0.5, 1),
				Size = UDim2.new(0.7, 0, 0, 64),
			}
		)
		claim.Activated:Connect(function()
			Net.get("ClaimDaily"):FireServer()
			Panels.close()
		end)
	end)
end

local function openSettings()
	Panels.open("settings", ClientState.text("settings.title"), function(content)
		Ui.label({
			Text = ClientState.text("settings.language"),
			Size = UDim2.new(1, 0, 0, 40),
			ZIndex = 43,
			Parent = content,
		})
		local names = { en = "English", de = "Deutsch" }
		for index, language in Lang.Supported do
			local active = ClientState.language == language
			local button = Panels.button(
				names[language] or language,
				if active then Theme.Colors.Good else Theme.Colors.Sky,
				content,
				{
					Position = UDim2.new((index - 1) * 0.5, 4, 0, 50),
					Size = UDim2.new(0.5, -8, 0, 64),
				}
			)
			button.Activated:Connect(function()
				ClientState.setLanguage(language)
				Net.get("SetLanguage"):FireServer(language)
				Panels.close()
				openSettings()
			end)
		end
	end)
end

local function makeButton(gui: ScreenGui, name: string, icon: string, order: number, color: Color3, onPress: () -> ())
	local button = Ui.new("TextButton", {
		Name = name,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 140 + (order - 1) * 70),
		Size = UDim2.fromOffset(64, 64),
		BackgroundColor3 = color,
		Font = Theme.Font,
		Text = icon,
		TextScaled = true,
		TextColor3 = Theme.Colors.Text,
		Parent = gui,
	}, {
		Ui.corner(18),
		Ui.stroke(4),
		Ui.new("UIPadding", {
			PaddingTop = UDim.new(0, 10),
			PaddingBottom = UDim.new(0, 22),
			PaddingLeft = UDim.new(0, 8),
			PaddingRight = UDim.new(0, 8),
		}),
	})
	local caption = Ui.label({
		Name = "Caption",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 20),
		Size = UDim2.new(1.3, 0, 0, 18),
		Text = "",
		Parent = button,
	})
	caption:SetAttribute("Key", "menu." .. name)
	button.Activated:Connect(onPress)
	buttons[name] = button
	return button
end

local function refreshCaptions()
	for _, button in buttons do
		local caption = button:FindFirstChild("Caption")
		if caption and caption:IsA("TextLabel") then
			caption.Text = ClientState.text(tostring(caption:GetAttribute("Key")))
		end
	end
end

function Menu.openShop()
	local open = extraPanels.shop
	if open then
		open()
	end
end

function Menu.init(gui: ScreenGui)
	makeButton(gui, "book", "📖", 1, Theme.Colors.Accent, openBook)
	local daily = makeButton(gui, "daily", "🎁", 2, Theme.Colors.Coin, openDaily)
	makeButton(gui, "shop", "🛒", 3, Theme.Colors.Good, Menu.openShop)
	makeButton(gui, "settings", "⚙", 4, Color3.fromRGB(130, 130, 160), openSettings)
	dailyDot = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.fromOffset(20, 20),
		BackgroundColor3 = Theme.Colors.Bad,
		Visible = false,
		ZIndex = 3,
		Parent = daily,
	}, { Ui.corner(10), Ui.stroke(2) })
	refreshCaptions()
	ClientState.LanguageChanged:Connect(refreshCaptions)

	-- Fenster neu zeichnen, wenn sich Daten aendern (z. B. nach dem Abholen)
	ClientState.Changed:Connect(function(key)
		if key == "bookRewards" and Panels.isOpen("book") then
			Panels.close()
			openBook()
		end
	end)

	local last = 0
	RunService.Heartbeat:Connect(function()
		if os.clock() - last < 1 then
			return
		end
		last = os.clock()
		local data = ClientState.data
		local status = Rewards.daily(data.lastDaily or 0, data.dailyStreak or 0, os.time())
		dailyDot.Visible = status.ok and data.coins ~= nil
	end)
end

return Menu
