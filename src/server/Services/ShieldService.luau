--!strict
-- Basis-Schutzschild: 60 Sekunden kann niemand aus der Basis klauen, danach Abklingzeit.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)

local BaseService = require(script.Parent.BaseService)
local Guard = require(script.Parent.Guard)

local ShieldService = {}

local function onShield(player: Player)
	local index = BaseService.getBaseIndex(player)
	local base = index and BaseService.getBaseModel(index)
	if not base then
		Guard.notify(player, "error.noBase")
		return
	end
	local now = Workspace:GetServerTimeNow()
	local readyAt = base:GetAttribute("ShieldReadyAt")
	if type(readyAt) == "number" and readyAt > now then
		Guard.notify(player, "error.shieldCooldown")
		return
	end
	local untilTime = now + Config.Shield.Duration
	base:SetAttribute("ShieldUntil", untilTime)
	base:SetAttribute("ShieldReadyAt", untilTime + Config.Shield.Cooldown)
	Guard.notify(player, "shield.on", nil, "good")
end

-- Wenn eine Basis den Besitzer wechselt, Schild zuruecksetzen
local function reset(index: number)
	local base = BaseService.getBaseModel(index)
	if base then
		base:SetAttribute("ShieldUntil", 0)
		base:SetAttribute("ShieldReadyAt", 0)
	end
end

function ShieldService.start()
	Guard.connect("Shield", onShield)
	BaseService.Assigned:Connect(function(_player, index)
		reset(index)
	end)
end

return ShieldService
