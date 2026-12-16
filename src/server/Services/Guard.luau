--!strict
-- Schutz fuer alle RemoteEvents vom Client: Spam-Bremse und Fehlerfang.
-- Jeder Handler prueft danach selbst Typen, Entfernung, Besitz usw.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)

local Guard = {}

local counters: { [Player]: { [string]: { count: number, windowStart: number } } } = {}

local function allow(player: Player, name: string): boolean
	local now = os.clock()
	local perPlayer = counters[player]
	if not perPlayer then
		perPlayer = {}
		counters[player] = perPlayer
	end
	local entry = perPlayer[name]
	if not entry or now - entry.windowStart >= 1 then
		perPlayer[name] = { count = 1, windowStart = now }
		return true
	end
	entry.count += 1
	return entry.count <= Config.Remote.MaxRequestsPerSecond
end

-- Verbindet einen Handler mit einem Remote. Der Handler bekommt (player, ...) mit den
-- ungeprueften Werten vom Client.
function Guard.connect(name: string, handler: (Player, ...any) -> ())
	Net.get(name).OnServerEvent:Connect(function(player: Player, ...)
		if not allow(player, name) then
			return
		end
		local ok, err = pcall(handler, player, ...)
		if not ok then
			warn(string.format("[Guard] Fehler in %s von %s: %s", name, player.Name, tostring(err)))
		end
	end)
end

function Guard.notify(player: Player, key: string, vars: { [string]: any }?, kind: string?)
	Net.get("Notify"):FireClient(player, key, vars, kind or "error")
end

-- Position des Spielers (HumanoidRootPart) oder nil, wenn er gerade keinen Charakter hat
function Guard.rootPosition(player: Player): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return root.Position
end

Players.PlayerRemoving:Connect(function(player)
	counters[player] = nil
end)

return Guard
