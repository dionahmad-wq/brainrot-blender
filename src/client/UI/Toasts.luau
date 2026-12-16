--!strict
-- Kurze Meldungen oben in der Mitte ("Zu wenig Muenzen!")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)

local Toasts = {}

local container: Frame? = nil

function Toasts.init(gui: ScreenGui)
	container = Ui.new("Frame", {
		Name = "Toasts",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 134),
		Size = UDim2.fromOffset(360, 200),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		Ui.new("UIListLayout", {
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 6),
		}),
	})
end

local order = 0
function Toasts.show(text: string, kind: string?)
	local parent = container
	if not parent then
		return
	end
	-- Hoechstens 3 Meldungen gleichzeitig
	local existing: { Instance } = {}
	for _, child in parent:GetChildren() do
		if child:IsA("TextLabel") then
			table.insert(existing, child)
		end
	end
	if #existing >= 3 then
		existing[1]:Destroy()
	end
	order += 1
	local color = if kind == "error"
		then Theme.Colors.Bad
		elseif kind == "good" then Theme.Colors.Good
		else Theme.Colors.Sky
	local label = Ui.label({
		Text = text,
		Size = UDim2.fromOffset(340, 44),
		BackgroundTransparency = 0,
		BackgroundColor3 = color,
		LayoutOrder = order,
		Parent = parent,
	})
	Ui.corner(12).Parent = label
	Ui.new("UIPadding", {
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10),
		PaddingTop = UDim.new(0, 5),
		PaddingBottom = UDim.new(0, 5),
		Parent = label,
	})
	local scale = Ui.new("UIScale", { Scale = 0.4, Parent = label })
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	task.delay(1.8, function()
		if label.Parent then
			local fade =
				TweenService:Create(label, TweenInfo.new(0.3), { BackgroundTransparency = 1, TextTransparency = 1 })
			fade:Play()
			fade.Completed:Wait()
			label:Destroy()
		end
	end)
end

-- Grosse Durchsage fuer alle (z. B. OHIO-Wesen), bunt blinkend
local bannerGui: ScreenGui? = nil
function Toasts.initBanner(gui: ScreenGui)
	bannerGui = gui
end

function Toasts.banner(text: string)
	local gui = bannerGui
	if not gui then
		return
	end
	local label = Ui.label({
		Text = text,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.3),
		Size = UDim2.new(0.9, 0, 0, 64),
		TextColor3 = Theme.Colors.Coin,
		ZIndex = 30,
		Parent = gui,
	})
	local scale = Ui.new("UIScale", { Scale = 0.2, Parent = label })
	TweenService:Create(scale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	task.spawn(function()
		local start = os.clock()
		while os.clock() - start < 5 and label.Parent do
			label.TextColor3 = Color3.fromHSV((os.clock() * 0.8) % 1, 0.7, 1)
			task.wait(0.05)
		end
		label:Destroy()
	end)
end

return Toasts
