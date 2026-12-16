--!strict
-- Startpunkt des Clients. Erst alle Empfaenger verbinden, dann den Server um Daten bitten.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)

local ClientState = require(script.Parent.ClientState)
local ConveyorView = require(script.Parent.Controllers.ConveyorView)
local Effects = require(script.Parent.Controllers.Effects)
local WorldSigns = require(script.Parent.Controllers.WorldSigns)
local Hud = require(script.Parent.UI.Hud)
local Toasts = require(script.Parent.UI.Toasts)
local Ui = require(script.Parent.UI.Ui)

local gui = Ui.screen("BrainrotHud", 1)
Toasts.init(gui)
Hud.init(gui)
ConveyorView.init()
task.spawn(WorldSigns.init)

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
	Effects.shake(0.25, 0.15)
end)

Net.get("RequestSync"):FireServer()
