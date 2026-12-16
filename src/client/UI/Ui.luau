--!strict
-- Kleine Helfer zum Bauen von Oberflaechen per Code.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Theme = require(script.Parent.Theme)

local Ui = {}

-- Erstellt eine Instanz mit Eigenschaften und Kindern.
function Ui.new(className: string, props: { [string]: any }?, children: { Instance }?): any
	local instance = Instance.new(className) :: any
	local parent = nil
	if props then
		for key, value in props do
			if key == "Parent" then
				parent = value
			else
				instance[key] = value
			end
		end
	end
	if children then
		for _, child in children do
			child.Parent = instance
		end
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

function Ui.corner(radius: number?): UICorner
	return Ui.new("UICorner", { CornerRadius = UDim.new(0, radius or 14) })
end

function Ui.stroke(thickness: number?, color: Color3?): UIStroke
	return Ui.new("UIStroke", {
		Thickness = thickness or 3,
		Color = color or Theme.Colors.Outline,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

-- Dicker Text mit Umrandung
function Ui.label(props: { [string]: any }): TextLabel
	local defaults: { [string]: any } = {
		BackgroundTransparency = 1,
		Font = Theme.Font,
		TextColor3 = Theme.Colors.Text,
		TextScaled = true,
		TextStrokeTransparency = 1,
	}
	for key, value in props do
		defaults[key] = value
	end
	local label = Ui.new("TextLabel", defaults)
	Ui.new("UIStroke", {
		Thickness = 2.5,
		Color = Theme.Colors.Outline,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		Parent = label,
	})
	return label
end

function Ui.screen(name: string, displayOrder: number?): ScreenGui
	local player = Players.LocalPlayer
	local gui = Ui.new("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = displayOrder or 0,
		Parent = player:WaitForChild("PlayerGui"),
	})
	-- Groesse an den Bildschirm anpassen (Handy zuerst)
	local scale = Ui.new("UIScale", { Parent = gui })
	local function update()
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local size = camera.ViewportSize
		local shortSide = math.min(size.X, size.Y)
		scale.Scale = math.clamp(shortSide / 520, 0.65, 1.35)
	end
	update()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	end
	return gui
end

-- 3D-Vorschau eines Models in einem ViewportFrame
function Ui.viewport(model: Model, height: number, parent: Instance): ViewportFrame
	local viewport = Ui.new("ViewportFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(200, 200, 200),
		LightColor = Color3.fromRGB(255, 255, 255),
		LightDirection = Vector3.new(-1, -1, 1),
		Parent = parent,
	})
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	camera.CFrame = CFrame.lookAt(
		Vector3.new(height * 0.6, height * 0.85, -height * 1.9),
		Vector3.new(0, height * 0.48, 0)
	)
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	model:PivotTo(CFrame.identity)
	model.Parent = viewport
	return viewport
end

return Ui
