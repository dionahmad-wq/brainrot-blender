--!strict
-- Ein Fenster in der Mitte (Sammelbuch, Taeglich, Shop, Optionen). Immer nur eins offen.
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)

local Panels = {}

local gui: ScreenGui
local current: Frame? = nil
local currentName: string? = nil
local onCloseCallback: (() -> ())? = nil

function Panels.init(screen: ScreenGui)
	gui = screen
end

function Panels.close()
	local frame = current
	current = nil
	currentName = nil
	if frame then
		frame:Destroy()
	end
	local callback = onCloseCallback
	onCloseCallback = nil
	if callback then
		callback()
	end
end

function Panels.isOpen(name: string): boolean
	return currentName == name
end

-- Oeffnet ein Fenster. `build` bekommt den Inhaltsbereich. Gibt den Inhaltsbereich zurueck.
function Panels.open(name: string, title: string, build: (content: Frame) -> (), onClose: (() -> ())?): Frame?
	if currentName == name then
		Panels.close()
		return nil
	end
	Panels.close()
	onCloseCallback = onClose
	local backdrop = Ui.new("TextButton", {
		Name = "Panel_" .. name,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 40,
		Parent = gui,
	})
	backdrop.Activated:Connect(Panels.close)
	local panel = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.94, 0, 0.86, 0),
		BackgroundColor3 = Color3.fromRGB(60, 40, 120),
		Active = true,
		ZIndex = 41,
		Parent = backdrop,
	}, {
		Ui.corner(22),
		Ui.stroke(5),
		Ui.new("UISizeConstraint", { MaxSize = Vector2.new(620, 470) }),
	})
	Ui.label({
		Text = title,
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -90, 0, 44),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 42,
		Parent = panel,
	})
	local closeButton = Ui.new("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 8),
		Size = UDim2.fromOffset(52, 52),
		BackgroundColor3 = Theme.Colors.Bad,
		Font = Theme.Font,
		Text = "X",
		TextScaled = true,
		TextColor3 = Theme.Colors.Text,
		ZIndex = 42,
		Parent = panel,
	}, { Ui.corner(14), Ui.stroke(3) })
	closeButton.Activated:Connect(Panels.close)
	local content = Ui.new("Frame", {
		Position = UDim2.fromOffset(12, 64),
		Size = UDim2.new(1, -24, 1, -76),
		BackgroundTransparency = 1,
		ZIndex = 42,
		Parent = panel,
	})
	local scale = Ui.new("UIScale", { Scale = 0.6, Parent = panel })
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	current = backdrop
	currentName = name
	build(content)
	return content
end

-- Grosser bunter Knopf
function Panels.button(text: string, color: Color3, parent: Instance, props: { [string]: any }?): TextButton
	local base: { [string]: any } = {
		BackgroundColor3 = color,
		Font = Theme.Font,
		Text = text,
		TextScaled = true,
		TextColor3 = Theme.Colors.Text,
		ZIndex = 43,
		Parent = parent,
	}
	if props then
		for key, value in props do
			base[key] = value
		end
	end
	local button = Ui.new("TextButton", base, {
		Ui.corner(14),
		Ui.stroke(3),
		Ui.new("UIPadding", {
			PaddingTop = UDim.new(0, 6),
			PaddingBottom = UDim.new(0, 6),
			PaddingLeft = UDim.new(0, 6),
			PaddingRight = UDim.new(0, 6),
		}),
	})
	return button
end

return Panels
