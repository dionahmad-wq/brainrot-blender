--!strict
-- Tutorial nur mit Pfeilen und hoechstens 5 Woertern pro Schritt.
-- 1) 2 Zutaten antippen  2) zum Mixer laufen  3) MIXEN tippen  4) "Es verdient Muenzen"  5) Laufband zeigen
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)

local ClientState = require(script.Parent.Parent.ClientState)
local MixerController = require(script.Parent.MixerController)
local Theme = require(script.Parent.Parent.UI.Theme)
local Ui = require(script.Parent.Parent.UI.Ui)

local Tutorial = {}

type Step = "pick" | "walk" | "mix" | "wait" | "earn" | "buy" | "done"

local step: Step = "pick"
local stepStarted = 0
local label: TextLabel
local arrow: TextLabel
local beltArrow: Part

local function setStep(newStep: Step)
	if step ~= newStep then
		step = newStep
		stepStarted = os.clock()
	end
end

local function finish()
	if step ~= "done" then
		setStep("done")
		Net.get("TutorialDone"):FireServer()
	end
end

function Tutorial.onMixed()
	if step ~= "done" then
		setStep("wait")
	end
end

function Tutorial.onRevealClosed()
	if step == "wait" then
		setStep("earn")
	end
end

function Tutorial.onBought()
	if step == "buy" then
		finish()
	end
end

local function creatureCount(): number
	local count = 0
	for _ in ClientState.data.creatures or {} do
		count += 1
	end
	return count
end

local function update()
	local data = ClientState.data
	if data.tutorialDone == true and step ~= "done" then
		step = "done"
	end
	if data.coins == nil then
		label.Visible = false
		arrow.Visible = false
		return
	end
	-- Automatische Schritte am Anfang
	if step == "pick" or step == "walk" or step == "mix" then
		if creatureCount() > 0 then
			setStep("earn")
		elseif MixerController.selectionCount() < 2 then
			setStep("pick")
		elseif not MixerController.isNearMixer() then
			setStep("walk")
		else
			setStep("mix")
		end
	elseif step == "earn" and os.clock() - stepStarted > 5 then
		setStep("buy")
	elseif step == "buy" and os.clock() - stepStarted > 25 then
		finish()
	elseif step == "wait" and os.clock() - stepStarted > Config.Mixer.Duration + 9 then
		setStep("earn")
	end

	local bob = math.sin(os.clock() * 6) * 8
	label.Visible = step ~= "done" and step ~= "wait"
	arrow.Visible = label.Visible
	beltArrow.Transparency = if step == "buy" then 0 else 1
	if step == "pick" then
		label.Text = ClientState.text("tut.pick")
		label.Position = UDim2.new(0, 110, 0.35, 0)
		label.AnchorPoint = Vector2.new(0, 0.5)
		arrow.Text = "◀"
		arrow.Position = UDim2.new(0, 100 + bob, 0.35, 40)
	elseif step == "walk" then
		label.Text = ClientState.text("tut.walk")
		label.Position = UDim2.fromScale(0.5, 0.62)
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		arrow.Visible = false
	elseif step == "mix" then
		label.Text = ClientState.text("tut.mix")
		label.Position = UDim2.new(0.5, 0, 1, -180)
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		arrow.Text = "▼"
		arrow.Position = UDim2.new(0.5, -25, 1, -150 + bob)
	elseif step == "earn" then
		label.Text = ClientState.text("tut.earn")
		label.Position = UDim2.new(0.5, 0, 0, 150)
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		arrow.Text = "▲"
		arrow.Position = UDim2.new(0.5, -25, 0, 70 + bob)
	elseif step == "buy" then
		label.Text = ClientState.text("tut.buy")
		label.Position = UDim2.fromScale(0.5, 0.62)
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		arrow.Visible = false
		local c = Config.Conveyor
		beltArrow.CFrame = CFrame.new((c.StartX + c.EndX) / 2, Config.Map.GroundY + 16 + bob / 8, c.Z)
			* CFrame.Angles(0, os.clock() * 2, 0)
	end
end

function Tutorial.init(gui: ScreenGui)
	label = Ui.label({
		Size = UDim2.fromOffset(320, 46),
		TextColor3 = Theme.Colors.Coin,
		Visible = false,
		ZIndex = 8,
		Parent = gui,
	})
	arrow = Ui.label({
		Size = UDim2.fromOffset(50, 50),
		TextColor3 = Theme.Colors.Coin,
		Visible = false,
		ZIndex = 8,
		Parent = gui,
	})
	beltArrow = Instance.new("Part")
	beltArrow.Name = "TutorialBeltArrow"
	beltArrow.Shape = Enum.PartType.Ball
	beltArrow.Size = Vector3.new(3, 3, 3)
	beltArrow.Material = Enum.Material.Neon
	beltArrow.Color = Theme.Colors.Coin
	beltArrow.Anchored = true
	beltArrow.CanCollide = false
	beltArrow.CanQuery = false
	beltArrow.CanTouch = false
	beltArrow.Transparency = 1
	beltArrow.Parent = Workspace
	RunService.Heartbeat:Connect(update)
end

return Tutorial
