--!strict
-- Startpunkt des Clients. Erst alle Empfaenger verbinden, dann den Server um Daten bitten.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)

local ClientState = require(script.Parent.ClientState)
local ConveyorView = require(script.Parent.Controllers.ConveyorView)
local CreatureView = require(script.Parent.Controllers.CreatureView)
local MixerController = require(script.Parent.Controllers.MixerController)
local MixerView = require(script.Parent.Controllers.MixerView)
local StealController = require(script.Parent.Controllers.StealController)
local Tutorial = require(script.Parent.Controllers.Tutorial)
local EventHud = require(script.Parent.UI.EventHud)
local Menu = require(script.Parent.UI.Menu)
local Panels = require(script.Parent.UI.Panels)
local ShopPanel = require(script.Parent.UI.ShopPanel)
local Effects = require(script.Parent.Controllers.Effects)
local WorldSigns = require(script.Parent.Controllers.WorldSigns)
local Hud = require(script.Parent.UI.Hud)
local Reveal = require(script.Parent.UI.Reveal)
local Toasts = require(script.Parent.UI.Toasts)
local Ui = require(script.Parent.UI.Ui)

local gui = Ui.screen("BrainrotHud", 1)
local revealGui = Ui.screen("BrainrotReveal", 10)
Toasts.init(gui)
Toasts.initBanner(revealGui)
Hud.init(gui)
MixerController.init(gui)
StealController.init(gui)
EventHud.init(gui)
Menu.init(gui)
ShopPanel.init()
Tutorial.init(gui)
local panelGui = Ui.screen("BrainrotPanels", 5)
Panels.init(panelGui)
Reveal.init(revealGui)
Reveal.Closed = function()
	Tutorial.onRevealClosed()
end
ConveyorView.init()
MixerView.init()
task.spawn(WorldSigns.init)
task.spawn(CreatureView.init)

Net.get("State").OnClientEvent:Connect(function(patch: any)
	if type(patch) == "table" then
		ClientState.applyPatch(patch)
	end
end)

Net.get("Notify").OnClientEvent:Connect(function(key: any, vars: any, kind: any)
	if type(key) ~= "string" then
		return
	end
	Toasts.show(ClientState.text(key, if type(vars) == "table" then vars else nil), kind)
	if kind == "error" then
		Effects.sound("Error", 0.4)
	end
end)

Net.get("BaseAssigned").OnClientEvent:Connect(function(index: any)
	if type(index) == "number" then
		ClientState.baseIndex = index
		ClientState.BaseAssigned:Fire(index)
	end
end)

Net.get("Bought").OnClientEvent:Connect(function(ingredientId: any)
	if type(ingredientId) ~= "string" then
		return
	end
	Toasts.show(ClientState.text("conveyor.bought", { item = ClientState.ingredientName(ingredientId) }), "good")
	Hud.flashChip(ingredientId)
	Tutorial.onBought()
	Effects.shake(0.25, 0.15)
end)

Net.get("MixResult").OnClientEvent:Connect(function(result: any)
	if
		type(result) ~= "table"
		or type(result.kind) ~= "string"
		or type(result.rarity) ~= "string"
		or type(result.income) ~= "number"
	then
		return
	end
	MixerController.onMixStarted()
	Tutorial.onMixed()
	Reveal.play(result)
end)

Net.get("Announce").OnClientEvent:Connect(function(key: any, vars: any)
	if type(key) == "string" then
		Toasts.banner(ClientState.text(key, if type(vars) == "table" then vars else nil))
		Effects.sound("Whoosh", 0.7)
	end
end)

Net.get("BigMessage").OnClientEvent:Connect(function(key: any, vars: any)
	if type(key) == "string" then
		Toasts.banner(ClientState.text(key, if type(vars) == "table" then vars else nil))
		Effects.sound("Coin", 0.8)
		Effects.shake(0.3, 0.2)
	end
end)

Net.get("RequestSync"):FireServer()
