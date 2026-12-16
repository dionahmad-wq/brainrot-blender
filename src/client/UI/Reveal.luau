--!strict
-- Die grosse Enthuellung nach dem Mixen. Muss so witzig sein, dass man sie aufnimmt:
-- Spannung (Kamera wackelt immer staerker) -> schwarzer Schatten -> PLOPP, Farbe, Name Silbe fuer Silbe,
-- Seltenheit, Konfetti.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local CreatureArt = require(Shared.CreatureArt)
local Creatures = require(Shared.Creatures)
local Format = require(Shared.Format)

local ClientState = require(script.Parent.Parent.ClientState)
local Effects = require(script.Parent.Parent.Controllers.Effects)
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)

local Reveal = {}

export type Result = {
	uid: string,
	kind: string,
	rarity: string,
	mutation: string?,
	income: number,
	isNew: boolean,
}

local gui: ScreenGui
local current: Frame? = nil
local token = 0

local function tween(instance: Instance, time: number, props: { [string]: any }, style: Enum.EasingStyle?)
	local t = TweenService:Create(
		instance,
		TweenInfo.new(time, style or Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		props :: any
	)
	t:Play()
	return t
end

Reveal.Closed = nil :: (() -> ())?

local function close()
	local frame = current
	if not frame then
		return
	end
	current = nil
	local callback = Reveal.Closed
	if callback then
		task.spawn(callback)
	end
	local fade = tween(frame, 0.25, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
	for _, child in frame:GetChildren() do
		if child:IsA("GuiObject") then
			child.Visible = false
		end
	end
	fade.Completed:Once(function()
		frame:Destroy()
	end)
end

local function confetti(parent: Frame, amount: number)
	for _ = 1, amount do
		local piece = Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.45),
			Size = UDim2.fromOffset(math.random(10, 18), math.random(6, 12)),
			BackgroundColor3 = Color3.fromHSV(math.random(), 0.8, 1),
			Rotation = math.random(0, 360),
			ZIndex = 20,
			Parent = parent,
		})
		local target = UDim2.fromScale(math.random() * 1.2 - 0.1, 1.1 + math.random() * 0.2)
		-- erst nach oben spritzen, dann runterfallen
		local up = UDim2.fromScale(0.5 + (math.random() - 0.5) * 0.9, 0.1 + math.random() * 0.3)
		local first = tween(piece, 0.45, { Position = up, Rotation = math.random(-360, 360) }, Enum.EasingStyle.Quad)
		first.Completed:Once(function()
			local second = TweenService:Create(
				piece,
				TweenInfo.new(1.6 + math.random(), Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Position = target, Rotation = math.random(-720, 720) }
			)
			second:Play()
			second.Completed:Once(function()
				piece:Destroy()
			end)
		end)
	end
end

local function setSilhouette(model: Model, on: boolean)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= "Root" then
			if on then
				part:SetAttribute("RealColor", part.Color)
				part:SetAttribute("RealMaterial", part.Material.Name)
				part:SetAttribute("RealReflectance", part.Reflectance)
				part.Color = Color3.fromRGB(15, 10, 30)
				part.Material = Enum.Material.SmoothPlastic
				part.Reflectance = 0
			else
				local color = part:GetAttribute("RealColor")
				if typeof(color) == "Color3" then
					part.Color = color
				end
				local material = part:GetAttribute("RealMaterial")
				if type(material) == "string" then
					part.Material = (Enum.Material :: any)[material]
				end
				local reflectance = part:GetAttribute("RealReflectance")
				if type(reflectance) == "number" then
					part.Reflectance = reflectance
				end
			end
		end
	end
end

local function show(result: Result, myToken: number)
	if myToken ~= token then
		return
	end
	close()
	local kind = Creatures.getKind(result.kind)
	if not kind then
		return
	end
	local rarityColor = CreatureArt.rarityColor(result.rarity)

	local frame = Ui.new("Frame", {
		Name = "Reveal",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(20, 10, 40),
		BackgroundTransparency = 1,
		ZIndex = 10,
		Active = true,
		Parent = gui,
	})
	current = frame
	tween(frame, 0.3, { BackgroundTransparency = 0.25 }, Enum.EasingStyle.Quad)

	-- Drehende Strahlen hinter dem Wesen (Farbe der Seltenheit)
	local rays = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(560, 560),
		BackgroundTransparency = 1,
		ZIndex = 11,
		Parent = frame,
	})
	for i = 0, 5 do
		Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, 0, 0, 46),
			BackgroundColor3 = rarityColor,
			BackgroundTransparency = 0.6,
			Rotation = i * 30,
			BorderSizePixel = 0,
			ZIndex = 11,
			Parent = rays,
		})
	end

	-- Das Wesen in 3D
	local holder = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(340, 340),
		BackgroundTransparency = 1,
		ZIndex = 12,
		Parent = frame,
	})
	local holderScale = Ui.new("UIScale", { Scale = 0, Parent = holder })
	local model = CreatureArt.build(result.kind, result.rarity, result.mutation, { anchored = true })
	local height = (model:GetAttribute("Height") :: number?) or 6
	local viewport = Ui.new("ViewportFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(190, 190, 190),
		LightColor = Color3.fromRGB(255, 255, 255),
		LightDirection = Vector3.new(-1, -1, 1),
		ZIndex = 12,
		Parent = holder,
	})
	local camera = Instance.new("Camera")
	camera.FieldOfView = 35
	camera.CFrame = CFrame.lookAt(Vector3.new(0, height * 0.55, -(height * 1.7 + 4)), Vector3.new(0, height * 0.48, 0))
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	model:PivotTo(CFrame.identity)
	model.Parent = viewport
	setSilhouette(model, true)

	-- Texte
	local nameLabel = Ui.label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.68),
		Size = UDim2.new(0.92, 0, 0, 70),
		Text = "",
		ZIndex = 13,
		Parent = frame,
	})
	local nameScale = Ui.new("UIScale", { Parent = nameLabel })
	local rarityLabel = Ui.label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.68),
		Size = UDim2.fromOffset(260, 42),
		Text = "",
		TextColor3 = rarityColor,
		ZIndex = 13,
		Visible = false,
		Parent = frame,
	})
	rarityLabel.Position = UDim2.new(0.5, 0, 0.68, 74)
	local incomeLabel = Ui.label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.68, 118),
		Size = UDim2.fromOffset(220, 34),
		Text = "",
		TextColor3 = Theme.Colors.Good,
		ZIndex = 13,
		Visible = false,
		Parent = frame,
	})
	local newBadge = Ui.label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.72, 0.2),
		Size = UDim2.fromOffset(120, 50),
		Text = ClientState.text("reveal.new"),
		BackgroundTransparency = 0,
		BackgroundColor3 = Theme.Colors.Accent,
		Rotation = 12,
		ZIndex = 14,
		Visible = false,
		Parent = frame,
	})
	Ui.corner(12).Parent = newBadge
	local okButton = Ui.new("TextButton", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -20),
		Size = UDim2.fromOffset(200, 62),
		BackgroundColor3 = Theme.Colors.Good,
		Font = Theme.Font,
		TextScaled = true,
		TextColor3 = Theme.Colors.Text,
		Text = ClientState.text("reveal.ok"),
		ZIndex = 14,
		Visible = false,
		Parent = frame,
	}, { Ui.corner(18), Ui.stroke(4) })
	okButton.Activated:Connect(close)

	-- Drehen und Strahlen kreisen lassen
	local spin = RunService.RenderStepped:Connect(function(dt)
		rays.Rotation += dt * 25
		local t = os.clock()
		model:PivotTo(CFrame.Angles(0, math.sin(t * 1.3) * 0.6 + math.pi * 0.08, 0))
	end)
	frame.Destroying:Connect(function()
		spin:Disconnect()
	end)

	-- Ablauf
	tween(holderScale, 0.45, { Scale = 1 })
	Effects.sound("Whoosh", 0.6)
	task.wait(0.7)
	if current ~= frame then
		return
	end
	-- PLOPP: Farbe!
	setSilhouette(model, false)
	holderScale.Scale = 1.35
	tween(holderScale, 0.35, { Scale = 1 })
	Effects.sound("Plop", 0.8)
	Effects.shake(0.6, 0.3)
	local mutation = Creatures.getMutation(result.mutation)
	confetti(frame, if result.rarity == "OHIO" then 60 elseif mutation then 45 else 28)

	-- Name Silbe fuer Silbe: "Toasterino ..." dann "... Gansolini!"
	local words = string.split(kind.name, " ")
	local shown = ""
	for index, word in words do
		shown = if index == 1 then word else shown .. " " .. word
		nameLabel.Text = shown .. if index == #words then "!" else "..."
		nameScale.Scale = 1.4
		tween(nameScale, 0.3, { Scale = 1 })
		Effects.sound("Plop", 0.5, 1 + index * 0.15)
		task.wait(0.45)
		if current ~= frame then
			return
		end
	end

	local rarityText = ClientState.text("rarity." .. result.rarity)
	if mutation then
		rarityText = ClientState.text("mutation." .. mutation.id) .. " · " .. rarityText
	end
	rarityLabel.Text = string.upper(rarityText)
	rarityLabel.Visible = true
	local rarityScale = Ui.new("UIScale", { Scale = 2, Parent = rarityLabel })
	tween(rarityScale, 0.35, { Scale = 1 })
	if result.rarity == "OHIO" or result.rarity == "Sigma" then
		Effects.shake(1.2, 0.6)
	end
	task.wait(0.3)
	incomeLabel.Text = "$ " .. ClientState.text("reveal.perSecond", { amount = Format.short(result.income) })
	if result.income < 10 then
		-- kleine Werte mit Nachkommastelle zeigen
		incomeLabel.Text = "$ "
			.. ClientState.text("reveal.perSecond", { amount = string.format("%.1f", result.income) })
	end
	incomeLabel.Visible = true
	newBadge.Visible = result.isNew
	okButton.Visible = true
	Effects.sound("Coin", 0.6)

	task.delay(7, function()
		if current == frame then
			close()
		end
	end)
end

-- Wird aufgerufen, sobald der Server das Mixen bestaetigt (Ergebnis steht schon fest).
function Reveal.play(result: Result)
	token += 1
	local myToken = token
	-- Spannung: Kamera wackelt immer mehr
	task.spawn(function()
		local steps = 6
		for i = 1, steps do
			Effects.shake(0.1 + i * 0.08, Config.Mixer.Duration / steps)
			task.wait(Config.Mixer.Duration / steps)
		end
	end)
	task.delay(Config.Mixer.Duration, function()
		show(result, myToken)
	end)
end

function Reveal.init(screen: ScreenGui)
	gui = screen
end

return Reveal
